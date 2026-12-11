import StreakCore
import SwiftUI

struct WidgetView: View {
    @ObservedObject var store: WidgetStore
    @ObservedObject var panel: PanelState
    @State private var newItem = ""
    @State private var adding = false

    private var doneCount: Int { store.items.filter(\.done).count }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            if let error = store.error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(Array(store.items.enumerated()), id: \.offset) { index, item in
                row(index: index, item: item)
            }
            if adding {
                TextField("New daily item", text: $newItem)
                    .textFieldStyle(.roundedBorder)
                    .font(.callout)
                    .onSubmit {
                        store.add(newItem)
                        newItem = ""
                        adding = false
                    }
                    .onExitCommand { adding = false; newItem = "" }
            }
            footer
        }
        .padding(14)
        .frame(width: 280, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .background(GeometryReader { proxy in
            Color.clear
                .onAppear { panel.contentSize = proxy.size }
                .onChange(of: proxy.size) { _, size in panel.contentSize = size }
        })
        .frame(maxHeight: .infinity, alignment: .top)
        .onChange(of: adding) { _, value in panel.editing = value }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Today")
                    .font(.headline)
                if let day = store.day {
                    Text(day.description)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button { panel.pinned.toggle() } label: {
                Image(systemName: panel.pinned ? "pin.fill" : "pin")
                    .rotationEffect(.degrees(45))
                    .foregroundStyle(panel.pinned ? Color.orange : Color.secondary)
            }
            .buttonStyle(.plain)
            .help(panel.pinned ? "Unpin: hide at the right edge" : "Pin: keep the panel open")
            VStack(alignment: .trailing, spacing: 1) {
                Text("🔥 \(store.current)")
                    .font(.title3.weight(.semibold).monospacedDigit())
                Text("best \(store.best)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .help("Days in a row with every item done")
        }
    }

    private func row(index: Int, item: DailyItem) -> some View {
        Button {
            store.toggle(index)
        } label: {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: item.done ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(item.done ? Color.green : Color.secondary)
                    .font(.body)
                Text(item.text)
                    .font(.callout)
                    .strikethrough(item.done, color: .secondary)
                    .foregroundStyle(item.done ? .secondary : .primary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("Remove item", role: .destructive) { store.remove(index) }
        }
    }

    private var footer: some View {
        HStack(spacing: 10) {
            Text("\(doneCount)/\(store.items.count)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
            Spacer()
            Button { adding.toggle() } label: { Image(systemName: "plus") }
                .help("Add a daily item")
            Button { store.openGoals() } label: { Image(systemName: "doc.text") }
                .help("Open \(store.goalsPath)")
            Button { NSApp.terminate(nil) } label: { Image(systemName: "xmark") }
                .help("Quit")
        }
        .buttonStyle(.borderless)
        .font(.caption)
    }
}

