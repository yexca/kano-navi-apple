import SwiftUI

/// A release's or work's detail in a wide window: the cover, title and
/// facts in a column of their own on the leading side, which scrolls on
/// its own when it is taller than the window, beside the tracks and the
/// rest of the record in a list that takes the remaining width. When the
/// window is too narrow to give the list room beside the column, as a Mac
/// window near its smallest, the summary heads the list instead. The
/// notice of a read that is not fresh tops the list either way.
struct WorksDetailColumns<Notice: View, Summary: View, Record: View>: View {
    @ViewBuilder let notice: Notice
    @ViewBuilder let summary: Summary
    @ViewBuilder let record: Record

    /// Room for the hero cover at its full width beside the list.
    @ScaledMetric(relativeTo: .body) private var summaryWidth: CGFloat = 340
    /// The narrowest the list gets beside the summary, so track credits
    /// keep a readable line.
    @ScaledMetric(relativeTo: .body) private var minimumRecordWidth: CGFloat = 420

    @State private var width: CGFloat?

    var body: some View {
        Group {
            if let width, width < summaryWidth + minimumRecordWidth {
                List {
                    notice
                    Section {
                        summary
                    }
                    record
                }
            } else {
                HStack(alignment: .top, spacing: 0) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            summary
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(width: summaryWidth)
                    Divider()
                    List {
                        notice
                        record
                    }
                }
            }
        }
        .onGeometryChange(for: CGFloat.self) { geometry in
            geometry.size.width
        } action: { newWidth in
            width = newWidth
        }
    }
}
