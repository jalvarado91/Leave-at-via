import SwiftUI
import SwiftData
import LeaveAtViaKit

struct ShareView: View {
    @StateObject private var vm: ShareViewModel
    let previewImage: UIImage?
    let onDismiss: () -> Void

    init(input: ShareInput, container: ModelContainer?, onDismiss: @escaping () -> Void) {
        _vm = StateObject(wrappedValue: ShareViewModel(input: input, container: container))
        self.previewImage = input.image
        self.onDismiss = onDismiss
    }

    var body: some View {
        NavigationStack {
            Form {
                // ── Preview image ──────────────────────────────────────────
                if let image = previewImage {
                    Section {
                        Image(uiImage: image)
                            .resizable().scaledToFit()
                            .frame(maxHeight: 160)
                            .cornerRadius(8)
                            .frame(maxWidth: .infinity)
                    }
                }

                // ── Extraction status ─────────────────────────────────────
                if vm.isExtracting {
                    Section {
                        HStack {
                            ProgressView()
                            Text("Extracting event details…")
                                .foregroundStyle(.secondary)
                        }
                    }
                } else if let source = vm.extractionSource {
                    Section {
                        Label("Extracted via \(source.rawValue)", systemImage: "wand.and.stars")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                // ── Editable fields ───────────────────────────────────────
                Section("Destination") {
                    TextField("Where are you going?", text: $vm.destination)
                }

                Section("Event Time") {
                    DatePicker("Date & time", selection: $vm.eventTime,
                               displayedComponents: [.date, .hourAndMinute])
                }

                Section("Route (optional)") {
                    TextField("Via… (e.g. A Train → 1 Train)", text: $vm.routeSummary)
                }

                Section("Buffer") {
                    Stepper("\(vm.bufferMinutes) min buffer",
                            value: $vm.bufferMinutes, in: 0...30, step: 5)
                }

                // ── Calculated leave-by ───────────────────────────────────
                Section {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Leave by")
                                .font(.caption).foregroundStyle(.secondary)
                            Text(DateParsingHelpers.leaveByLabel(for: vm.leaveByTime))
                                .font(.title2).fontWeight(.bold)
                        }
                        Spacer()
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.title).foregroundStyle(.blue)
                    }
                }
            }
            .navigationTitle("Leave at via")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { onDismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        vm.save()
                        onDismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(vm.destination.isEmpty || vm.isExtracting)
                }
            }
            .onAppear { vm.runExtraction() }
        }
    }

}
