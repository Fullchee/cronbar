import AppKit
import CronbarCore
import SwiftUI

internal struct JobActions: View {
    internal let store: JobStore
    internal let job: Job

    internal var body: some View {
        let header =
            [job.serviceDescription].compactMap(\.self) + job.scheduleExplanation + [job.command].compactMap(\.self)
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
