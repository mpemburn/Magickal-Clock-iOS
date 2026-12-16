import SwiftUI

struct PlanetaryAttributesView: View {
    let attributes: PlanetaryAttributes
    let onDone: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(attributes.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day().year()))
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 4)

                    VStack(alignment: .leading, spacing: 6) {
                        labeledTimeRow(label: "Start:", time: attributes.startTime)
                        labeledTimeRow(label: "End:", time: attributes.endTime)

                        HStack(spacing: 8) {
                            Text("Moon:")
                                .fontWeight(.semibold)
                            Text(attributes.moonPhase.displayTitle)
                            Text(attributes.moonPhase.emoji)
                        }
                        .font(.subheadline)
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(attributes.glyph)
                            .font(.title2)
                        Text(attributes.planetName)
                            .font(.title.bold())
                    }
                    .padding(.top, 2)

                    sectionBlock(title: "Overview", bodyText: attributes.overview)
                    sectionBlock(
                        title: "Planetary Nature and Qualities",
                        bodyText: attributes.natureAndQualities
                    )
                    sectionBlock(title: "Correspondences", bodyText: attributes.correspondences)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
            .navigationTitle("Planetary Hour")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: onDone)
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func labeledTimeRow(label: String, time: Date) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .fontWeight(.semibold)
            Text(time.formatted(date: .omitted, time: .shortened))
        }
        .font(.subheadline)
    }

    private func sectionBlock(title: String, bodyText: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.headline)
            Text(bodyText)
                .font(.body)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}