import SwiftUI

struct PageRowView: View {
    let page: Page

    var body: some View {
        HStack(spacing: 14) {
            Text(page.icon)
                .font(.title2)
                .frame(width: 36, height: 36)
                .background(Color(.secondarySystemFill))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(page.title)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                Text(page.updatedAt.relativeDescription)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }
}
