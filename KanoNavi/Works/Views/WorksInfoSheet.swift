import KanoNaviCore
import SwiftUI

/// What the Works entry folds behind its info button: how current the
/// collection is, and whose the covers and works are.
struct WorksInfoSheet: View {
    let updatedAt: JapanDate

    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            // A grouped form, unlike a Mac list, wraps its footer.
            Form {
                Section {
                    LabeledContent {
                        Text(verbatim: WorksDateFormat.date(updatedAt, locale: locale))
                            .monospacedDigit()
                    } label: {
                        Text(.Works.coveredThrough)
                    }
                } footer: {
                    Text(.Works.disclaimer)
                }
            }
            .formStyle(.grouped)
            .navigationTitle(.Works.info)
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        dismiss()
                    }
                }
            }
        }
        // A Mac sheet takes its content's ideal size, and a form has none,
        // so without one the sheet shows only its bar.
        .frame(idealWidth: 440, idealHeight: 360)
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            WorksInfoSheet(updatedAt: WorksPreviewData.works.updatedAt)
        }
}
