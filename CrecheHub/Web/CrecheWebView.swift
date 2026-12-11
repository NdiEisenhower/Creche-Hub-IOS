import SwiftUI
import WebKit

struct CrecheWebView: UIViewRepresentable {
    @ObservedObject var controller: WebPageController

    func makeUIView(context: Context) -> WKWebView {
        controller.webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        // State and navigation are managed directly by WebPageController
    }
}
