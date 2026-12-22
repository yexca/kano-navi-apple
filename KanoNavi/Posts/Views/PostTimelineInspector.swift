import KanoNaviCore
import SwiftUI

/// The timeline's controls side by side with it in the wide layout, in place
/// of the toolbar's menus and month picker: the kind and the account as
/// inline pickers, each account with its count, then Newest and the month
/// grid, a year at a time. A choice applies at once.
struct PostTimelineInspector: View {
    @Binding var kind: PostArchiveKind
    @Binding var account: String?
    /// The month the timeline starts at, or `nil` for the newest post.
    @Binding var start: ArchiveMonthKey?
    let accountOptions: [ArchiveFilterOption]
    /// The kind's month index, once it has loaded.
    let index: ArchiveMonthIndex?

    /// The month chosen in the grid, until it becomes the start.
    @State private var choice: MonthPickerChoice?
    /// The year the grid's arrows moved to, or `nil` for the start's year.
    @State private var browsedYear: Int?

    var body: some View {
        Form {
            Section {
                Picker(selection: $kind) {
                    ForEach(PostArchiveKind.menuOrder, id: \.self) { kind in
                        Label {
                            Text(kind.label)
                        } icon: {
                            Image(systemName: kind.symbol)
                        }
                        .tag(kind)
                    }
                } label: {
                    Text(.Posts.kind)
                }
                .labelsHidden()
                .accessibilityIdentifier("posts.inspector.kind")
            } header: {
                Text(.Posts.kind)
            }

            Section {
                Picker(selection: $account) {
                    ForEach(accountOptions) { option in
                        ArchiveFilterMenuItem(option: option)
                            .tag(option.code)
                    }
                } label: {
                    Text(.Posts.accountFilter)
                }
                .labelsHidden()
                .accessibilityIdentifier("posts.inspector.account")
            } header: {
                Text(.Posts.accountSection)
            }

            if let index, index.months.isEmpty == false {
                Section {
                    VStack(alignment: .leading, spacing: 16) {
                        MonthPickerNewestButton(isSelected: start == nil, action: chooseNewest)
                        MonthGridYearPager(
                            grid: MonthGrid(index: index, today: .today), selection: start, unit: .posts,
                            choice: $choice, browsedYear: $browsedYear)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text(.Posts.monthSection)
                }
            }
        }
        .formStyle(.grouped)
        .pickerStyle(.inline)
        .onChange(of: choice) {
            guard let choice else { return }
            self.choice = nil
            start = choice.month
        }
        .onChange(of: start) {
            browsedYear = nil
        }
    }

    /// Also brings the grid back to the newest year when the timeline
    /// already starts at its newest post.
    private func chooseNewest() {
        start = nil
        browsedYear = nil
    }
}
