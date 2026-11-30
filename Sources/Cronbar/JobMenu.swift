import AppKit
import CronbarCore
import ServiceManagement
import SwiftUI

internal struct JobMenu: View {
    internal let store: JobStore
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled

    internal var body: some View {
        if let error = store.actionError {
            Text(error)
            Divider()
        }
        if store.jobs.isEmpty {
            Text("No jobs in \(JobStore.agentsDirectory.path)")
        }
        ForEach(store.jobs) { job in
            Menu {
                JobActions(store: store, job: job)
            } label: {
                Label {
                    Text(job.summary)
                } icon: {
                    Image(nsImage: job.status.colouredImage)
                }
            }
        }
        Divider()
        Button("Open LaunchAgents Folder") {
            NSWorkspace.shared.open(JobStore.agentsDirectory)
        }
        Button("Refresh") { Task { await store.refresh() } }
            .keyboardShortcut("r")
        Toggle("Open at Login", isOn: $opensAtLogin)
            .onChange(of: opensAtLogin) { _, enabled in
                if enabled {
                    try? SMAppService.mainApp.register()
                } else {
                    try? SMAppService.mainApp.unregister()
                }
                opensAtLogin = SMAppService.mainApp.status == .enabled
            }
        Divider()
        Button("Quit Cronbar") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q")
    }
}
