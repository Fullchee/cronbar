import AppKit
import CronbarCore
import ServiceManagement
import SwiftUI

@main
struct CronbarApp: App {
    @State private var store = JobStore()

    var body: some Scene {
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
}

struct JobMenu: View {
    let store: JobStore
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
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
                try? enabled ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                opensAtLogin = SMAppService.mainApp.status == .enabled
            }
        Divider()
        Button("Quit Cronbar") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q")
    }
}

struct JobActions: View {
    let store: JobStore
    let job: Job

    var body: some View {
        let header = [job.serviceDescription].compactMap { $0 } + job.scheduleExplanation + [job.command].compactMap { $0 }
        ForEach(header, id: \.self) { Text(JobLoader.menuLine($0)) }
        if !header.isEmpty {
            Divider()
        }
        Button("Run Now", systemImage: "play.fill") { run(.runNow) }
        if job.state.isLoaded {
            Button("Turn Off", systemImage: "stop.fill") { run(.turnOff) }
        } else {
            Button("Turn On", systemImage: "power") { run(.turnOn) }
        }
        if let out = job.outLog {
            Button("Open Log", systemImage: "doc.text") { open(out) }
        }
        if let err = job.errorLog, err != job.outLog {
            Button("Open Error Log", systemImage: "doc.text.fill") { open(err) }
        }
        Button("Reveal Plist in Finder", systemImage: "folder") {
            NSWorkspace.shared.activateFileViewerSelecting([job.plistURL])
        }
    }

    private func run(_ action: JobAction) {
        Task { await store.perform(action, on: job) }
    }

    private func open(_ path: String) {
        NSWorkspace.shared.open(URL(fileURLWithPath: path))
    }
}

extension JobStatus {
    /// Palette symbols take one colour per layer; with one colour, the exclamation mark is drawn the same orange as its circle.
    var paletteColours: [NSColor] {
        switch self {
        case .on: [.systemGreen]
        case .off: [.systemRed]
        case .failing: [.white, .systemOrange]
        }
    }

    /// Menus tint template images monochrome, so the dot must be a non-template image to keep its colour.
    var colouredImage: NSImage {
        let symbol = NSImage(systemSymbolName: systemImage, accessibilityDescription: rawValue)!
        let image = symbol.withSymbolConfiguration(.init(paletteColors: paletteColours))!
        image.isTemplate = false
        return image
    }
}
