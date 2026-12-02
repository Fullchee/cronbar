import CronbarCore
import Foundation
import ServiceManagement
import SwiftUI

@main
internal struct CronbarApp: App {
    @State private var store = JobStore()

    internal var body: some Scene {
        MenuBarExtra {
            JobMenu(store: store)
        } label: {
            if store.failureCount > 0 {
                Label("\(store.failureCount)", systemImage: "clock.badge.exclamationmark")
                    .labelStyle(.titleAndIcon)
            } else {
                Image(systemName: "clock.arrow.circlepath")
            }
        }
    }

    internal init() {
        try? OpenAtLoginDefault.apply(defaults: .standard) { try SMAppService.mainApp.register() }
    }
}
