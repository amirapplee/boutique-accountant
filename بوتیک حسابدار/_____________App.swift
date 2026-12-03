//
//  _____________App.swift
//  بوتیک حسابدار
//

import SwiftUI
import SwiftData

@main
struct _____________App: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .modelContainer(for: Transaction.self)
        }
    }
}
