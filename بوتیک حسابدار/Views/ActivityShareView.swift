//
//  ActivityShareView.swift
//  بوتیک حسابدار
//

import SwiftUI
import UIKit

/// شیت اشتراک‌گذاری iOS برای فایل‌ها (PDF، پشتیبان و ...)
struct ActivityShareView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
