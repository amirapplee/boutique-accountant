//
//  _____________App.swift
//  بوتیک حسابدار
//

import SwiftUI
import SwiftData

@main
struct _____________App: App {
    init() {
        AIProviderStore.migrateIfNeeded()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .modelContainer(for: Transaction.self)
        }
    }
}
