import Foundation
import WebKit
import UIKit
import Combine

private final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    weak var delegate: WKScriptMessageHandler?

    init(delegate: WKScriptMessageHandler) {
        self.delegate = delegate
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        delegate?.userContentController(userContentController, didReceive: message)
    }
}

final class WebPageController: NSObject, ObservableObject {
    let webView: WKWebView

    @Published var pageTitle: String = "CrecheHub"
    @Published var currentURL: URL?
    @Published var portalMode: PortalMode = .guest
    @Published var canGoBack: Bool = false
    @Published var canGoForward: Bool = false
    @Published var isLoading: Bool = false
    @Published var estimatedProgress: Double = 0.0
    @Published var loadErrorMessage: String?

    // Live data bridged from CrecheHub DOM into native iOS chrome
    @Published var unreadNotificationBadge: String?
    @Published var reportsBadge: String?
    @Published var portalUserName: String?

    var onExternalURL: ((URL) -> Void)?
    var onDownloadedFile: ((URL) -> Void)?

    private var observations: [NSKeyValueObservation] = []
    private var hasLoadedInitialURL: Bool = false
    private var downloadDestinationURL: URL?
    private let refreshControl = UIRefreshControl()
    private let bridgeName = "crecheBridge"

    init(initialZoom: Double = 1.0) {
        let contentController = WKUserContentController()
        let startScript = WKUserScript(
            source: Self.earlyHideChromeScript(zoom: initialZoom),
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
        let endScript = WKUserScript(
            source: Self.postLoadBridgeScript(zoom: initialZoom),
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
        contentController.addUserScript(startScript)
        contentController.addUserScript(endScript)

        let config = WKWebViewConfiguration()
        config.userContentController = contentController
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.applicationNameForUserAgent = "CrecheHubiOS/1.0"

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.bounces = true
        webView.scrollView.alwaysBounceVertical = true
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        self.webView = webView

        super.init()

        contentController.add(WeakScriptMessageHandler(delegate: self), name: bridgeName)
        webView.navigationDelegate = self
        webView.uiDelegate = self

        refreshControl.tintColor = UIColor(red: 10/255, green: 165/255, blue: 194/255, alpha: 1)
        refreshControl.addTarget(self, action: #selector(handlePullToRefresh), for: .valueChanged)
        webView.scrollView.refreshControl = refreshControl

        setupObservers()
    }

    deinit {
        observations.forEach { $0.invalidate() }
        webView.configuration.userContentController.removeScriptMessageHandler(forName: bridgeName)
    }

    func loadInitialIfNeeded(url: URL) {
        guard !hasLoadedInitialURL else { return }
        hasLoadedInitialURL = true
        load(url: url)
    }

    func load(url: URL) {
        loadErrorMessage = nil
        hasLoadedInitialURL = true
        var request = URLRequest(url: url)
        request.cachePolicy = .useProtocolCachePolicy
        webView.load(request)
    }

    func reload() {
        loadErrorMessage = nil
        if webView.url != nil {
            webView.reload()
        } else if let url = currentURL ?? URL(string: "https://daycare.cagisys.com/") {
            load(url: url)
        }
    }

    func goBack() {
        if webView.canGoBack {
            webView.goBack()
        }
    }

    func goForward() {
        if webView.canGoForward {
            webView.goForward()
        }
    }

    func applyTextZoom(_ zoom: Double) {
        let percent = Int((zoom * 100).rounded())
        let js = "document.documentElement.style.webkitTextSizeAdjust = '\(percent)%';"
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    func triggerWebMoreSheet() {
        webView.evaluateJavaScript("if (typeof openMoreSheet === 'function') { openMoreSheet(); }", completionHandler: nil)
    }

    func triggerWebNotificationsDrawer() {
        webView.evaluateJavaScript("if (typeof openDrawer === 'function') { openDrawer(); }", completionHandler: nil)
    }

    func triggerWebCallPicker() {
        webView.evaluateJavaScript("if (typeof openCallPicker === 'function') { openCallPicker(); }", completionHandler: nil)
    }

    @objc private func handlePullToRefresh() {
        HapticManager.lightImpact()
        reload()
    }

    private func setupObservers() {
        observations.append(
            webView.observe(\.canGoBack, options: [.new]) { [weak self] view, _ in
                DispatchQueue.main.async { self?.canGoBack = view.canGoBack }
            }
        )
        observations.append(
            webView.observe(\.canGoForward, options: [.new]) { [weak self] view, _ in
                DispatchQueue.main.async { self?.canGoForward = view.canGoForward }
            }
        )
        observations.append(
            webView.observe(\.isLoading, options: [.new]) { [weak self] view, _ in
                DispatchQueue.main.async {
                    self?.isLoading = view.isLoading
                    if !view.isLoading {
                        self?.refreshControl.endRefreshing()
                    }
                }
            }
        )
        observations.append(
            webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
                DispatchQueue.main.async { self?.estimatedProgress = view.estimatedProgress }
            }
        )
        observations.append(
            webView.observe(\.title, options: [.new]) { [weak self] view, _ in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    let cleaned = (view.title ?? "")
                        .replacingOccurrences(of: " — CrecheHub", with: "")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    self.pageTitle = cleaned.isEmpty ? "CrecheHub" : cleaned
                }
            }
        )
        observations.append(
            webView.observe(\.url, options: [.new]) { [weak self] view, _ in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    self.currentURL = view.url
                    let detected = PortalMode.detect(from: view.url)
                    self.portalMode = detected
                    if detected == .guest {
                        self.unreadNotificationBadge = nil
                        self.reportsBadge = nil
                        self.portalUserName = nil
                    }
                }
            }
        )
    }

    private static func earlyHideChromeScript(zoom: Double) -> String {
        let percent = Int((zoom * 100).rounded())
        return """
        (function() {
            try {
                var css = [
                    '#pwaOverlay, .pwa-overlay, #notifBanner, .notif-banner { display: none !important; visibility: hidden !important; pointer-events: none !important; }',
                    'nav.tabbar, nav.pn-tabbar, nav.sn-tabbar, nav.desk-nav, nav[aria-label="Main"], .tabbar, .pn-tabbar, .sn-tabbar, .desk-nav { display: none !important; visibility: hidden !important; height: 0 !important; min-height: 0 !important; pointer-events: none !important; }',
                    ':root { --tabbar: 0px !important; }'
                ].join('\\n');

                function injectStyle() {
                    if (document.getElementById('crechehub-native-ios-style')) return;
                    var style = document.createElement('style');
                    style.id = 'crechehub-native-ios-style';
                    style.textContent = css;
                    (document.head || document.documentElement).appendChild(style);
                }

                if (document.documentElement) {
                    document.documentElement.setAttribute('data-native-ios', 'true');
                    document.documentElement.style.webkitTextSizeAdjust = '\(percent)%';
                    injectStyle();
                } else {
                    document.addEventListener('DOMContentLoaded', injectStyle, { once: true });
                }
            } catch (e) {}
        })();
        """
    }

    private static func postLoadBridgeScript(zoom: Double) -> String {
        let percent = Int((zoom * 100).rounded())
        return """
        (function() {
            try {
                document.documentElement.setAttribute('data-native-ios', 'true');
                document.documentElement.style.webkitTextSizeAdjust = '\(percent)%';

                function syncWithNative() {
                    var selectors = 'nav.tabbar, nav.pn-tabbar, nav.sn-tabbar, nav.desk-nav, nav[aria-label="Main"], .tabbar, .pn-tabbar, .sn-tabbar, .desk-nav';
                    var navs = document.querySelectorAll(selectors);
                    if (navs.length > 0) {
                        navs.forEach(function(el) {
                            el.style.setProperty('display', 'none', 'important');
                            el.style.setProperty('visibility', 'hidden', 'important');
                        });
                        if (document.body) {
                            document.body.style.setProperty('padding-bottom', '18px', 'important');
                        }
                    }

                    ['pwaOverlay', 'notifBanner'].forEach(function(id) {
                        var el = document.getElementById(id);
                        if (el) {
                            el.classList.remove('show');
                            el.style.setProperty('display', 'none', 'important');
                        }
                    });

                    var bell = document.querySelector('.bell-badge');
                    var bellText = bell ? bell.textContent.trim() : '';

                    var reportBadgeEl = document.querySelector('a[href*="report_card"] .badge');
                    var reportText = reportBadgeEl ? reportBadgeEl.textContent.trim() : '';

                    var userEl = document.querySelector('.who-name');
                    var userText = userEl ? userEl.textContent.trim() : '';

                    if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.crecheBridge) {
                        window.webkit.messageHandlers.crecheBridge.postMessage({
                            type: 'portalSync',
                            unreadNotifications: bellText,
                            pendingReports: reportText,
                            userName: userText
                        });
                    }
                }

                syncWithNative();

                if (typeof MutationObserver !== 'undefined' && document.body) {
                    var timer = null;
                    var observer = new MutationObserver(function() {
                        if (timer) clearTimeout(timer);
                        timer = setTimeout(syncWithNative, 120);
                    });
                    observer.observe(document.body, { childList: true, subtree: true });
                }
            } catch (e) {}
        })();
        """
    }

    private func topPresentingViewController() -> UIViewController? {
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }),
              let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
            return nil
        }
        var current = root
        while let presented = current.presentedViewController {
            current = presented
        }
        return current
    }
}

extension WebPageController: WKScriptMessageHandler {
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == bridgeName,
              let body = message.body as? [String: Any],
              let type = body["type"] as? String else { return }

        if type == "portalSync" {
            let unread = (body["unreadNotifications"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let reports = (body["pendingReports"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let user = (body["userName"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

            DispatchQueue.main.async {
                if !unread.isEmpty && unread != "0" {
                    self.unreadNotificationBadge = unread
                } else if self.portalMode == .guest {
                    self.unreadNotificationBadge = nil
                }

                if !reports.isEmpty && reports != "0" {
                    self.reportsBadge = reports
                } else if self.portalMode == .guest {
                    self.reportsBadge = nil
                }

                if !user.isEmpty {
                    self.portalUserName = user
                }
            }
        } else if type == "haptic" {
            DispatchQueue.main.async {
                HapticManager.lightImpact()
            }
        }
    }
}

extension WebPageController: WKNavigationDelegate {
    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        let scheme = (url.scheme ?? "").lowercased()
        if ["tel", "mailto", "sms", "whatsapp"].contains(scheme) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
            decisionHandler(.cancel)
            return
        }

        if scheme == "http" || scheme == "https" {
            let host = (url.host ?? "").lowercased()
            let isCrecheHubHost = host == "daycare.cagisys.com" || host.hasSuffix(".cagisys.com")

            if !isCrecheHubHost && navigationAction.navigationType == .linkActivated {
                DispatchQueue.main.async {
                    self.onExternalURL?(url)
                }
                decisionHandler(.cancel)
                return
            }

            if navigationAction.shouldPerformDownload {
                decisionHandler(.download)
                return
            }
        }

        decisionHandler(.allow)
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationResponse: WKNavigationResponse,
        decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
    ) {
        if !navigationResponse.canShowMIMEType {
            decisionHandler(.download)
            return
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        download.delegate = self
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        download.delegate = self
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        DispatchQueue.main.async {
            self.loadErrorMessage = nil
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        DispatchQueue.main.async {
            self.loadErrorMessage = nil
            self.refreshControl.endRefreshing()
            self.portalMode = PortalMode.detect(from: webView.url)
        }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handleNavigationError(error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handleNavigationError(error)
    }

    private func handleNavigationError(_ error: Error) {
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
            return
        }
        DispatchQueue.main.async {
            self.refreshControl.endRefreshing()
            self.loadErrorMessage = error.localizedDescription
        }
    }
}

extension WebPageController: WKUIDelegate {
    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if let url = navigationAction.request.url {
            let host = (url.host ?? "").lowercased()
            if host == "daycare.cagisys.com" || host.hasSuffix(".cagisys.com") {
                webView.load(navigationAction.request)
            } else {
                DispatchQueue.main.async {
                    self.onExternalURL?(url)
                }
            }
        }
        return nil
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping () -> Void
    ) {
        guard let presenter = topPresentingViewController() else {
            completionHandler()
            return
        }
        let alert = UIAlertController(title: "CrecheHub", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        presenter.present(alert, animated: true)
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (Bool) -> Void
    ) {
        guard let presenter = topPresentingViewController() else {
            completionHandler(false)
            return
        }
        let alert = UIAlertController(title: "CrecheHub", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        presenter.present(alert, animated: true)
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptTextInputPanelWithPrompt prompt: String,
        defaultText: String?,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (String?) -> Void
    ) {
        guard let presenter = topPresentingViewController() else {
            completionHandler(nil)
            return
        }
        let alert = UIAlertController(title: "CrecheHub", message: prompt, preferredStyle: .alert)
        alert.addTextField { $0.text = defaultText }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(nil) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
            completionHandler(alert.textFields?.first?.text)
        })
        presenter.present(alert, animated: true)
    }

    @available(iOS 15.0, *)
    func webView(
        _ webView: WKWebView,
        requestMediaCapturePermissionFor origin: WKSecurityOrigin,
        initiatedByFrame frame: WKFrameInfo,
        type: WKMediaCaptureType,
        decisionHandler: @escaping (WKPermissionDecision) -> Void
    ) {
        let host = origin.host.lowercased()
        if host == "daycare.cagisys.com" || host.hasSuffix(".cagisys.com") {
            decisionHandler(.grant)
        } else {
            decisionHandler(.prompt)
        }
    }
}

extension WebPageController: WKDownloadDelegate {
    func download(
        _ download: WKDownload,
        decideDestinationUsing response: URLResponse,
        suggestedFilename: String,
        completionHandler: @escaping (URL?) -> Void
    ) {
        let safeName = suggestedFilename.isEmpty ? "CrecheHub-Document.pdf" : suggestedFilename
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(safeName)
        try? FileManager.default.removeItem(at: tempURL)
        self.downloadDestinationURL = tempURL
        completionHandler(tempURL)
    }

    func downloadDidFinish(_ download: WKDownload) {
        guard let fileURL = downloadDestinationURL else { return }
        DispatchQueue.main.async {
            self.onDownloadedFile?(fileURL)
        }
    }
}

final class WebTabStore: ObservableObject {
    let controller: WebPageController

    @Published var externalSafariURL: URL?
    @Published var downloadedFileURL: URL?

    init(initialZoom: Double = 1.0) {
        let controller = WebPageController(initialZoom: initialZoom)
        self.controller = controller
        controller.onExternalURL = { [weak self] url in
            self?.externalSafariURL = url
        }
        controller.onDownloadedFile = { [weak self] fileURL in
            self?.downloadedFileURL = fileURL
        }
    }

    func load(url: URL) {
        controller.load(url: url)
    }

    func loadInitialIfNeeded(tab: AppTab, language: CrecheLanguage) {
        if let url = tab.url(language: language) ?? URL(string: "https://daycare.cagisys.com/") {
            controller.loadInitialIfNeeded(url: url)
        }
    }

    func applyTextZoom(_ zoom: Double) {
        controller.applyTextZoom(zoom)
    }

    func applyLanguage(_ language: CrecheLanguage) {
        if let url = URL(string: "https://daycare.cagisys.com/portal/parent/login.php?lang=\(language.rawValue)"),
           controller.portalMode == .guest {
            controller.load(url: url)
        }
    }

    func clearWebsiteData(completion: @escaping () -> Void) {
        let dataTypes = WKWebsiteDataStore.allWebsiteDataTypes()
        WKWebsiteDataStore.default().removeData(ofTypes: dataTypes, modifiedSince: .distantPast) {
            DispatchQueue.main.async {
                HapticManager.success()
                self.controller.portalMode = .guest
                self.controller.unreadNotificationBadge = nil
                self.controller.reportsBadge = nil
                self.controller.portalUserName = nil
                if let home = URL(string: "https://daycare.cagisys.com/") {
                    self.controller.load(url: home)
                }
                completion()
            }
        }
    }
}
