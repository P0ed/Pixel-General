import COR
import SwiftUI
import UniformTypeIdentifiers

@main
struct MapEditorApp: App {
	var body: some Scene {
		DocumentGroup(newDocument: MapDocument()) { file in
			EditorView(map: file.$document.map)
		}
		.defaultSize(width: 980, height: 760)
	}
}

struct MapDocument: FileDocument {
	static let readableContentTypes = [UTType(exportedAs: "p0.pg.scenario-map", conformingTo: .plainText)]

	var map = ScenarioMap.Draft(name: "Untitled")

	init() {}

	init(configuration: ReadConfiguration) throws {
		guard let data = configuration.file.regularFileContents, let text = String(data: data, encoding: .utf8) else {
			throw CocoaError(.fileReadCorruptFile)
		}
		map = try ScenarioMap.Draft(text: text)
	}

	func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
		let scenario = try ScenarioMap(map)
		return FileWrapper(regularFileWithContents: Data(scenario.text.utf8))
	}
}

extension ScenarioMap.Tile {
	var label: String {
		switch self {
		case .first: "Starting city 1"
		case .second: "Starting city 2"
		case .bridgeWE: "Bridge E–W"
		case .bridgeSN: "Bridge N–S"
		default: terrain.description.capitalized
		}
	}

	var color: Color {
		let rgb = colorRGB
		return Color(
			red: Double(rgb >> 16) / 255,
			green: Double(rgb >> 8 & 255) / 255,
			blue: Double(rgb & 255) / 255
		)
	}
}

struct EditorView: View {
	@Binding var map: ScenarioMap.Draft
	@State private var brush = ScenarioMap.Tile.forest
	@State private var showGrid = true

	private var problem: String? {
		do {
			_ = try ScenarioMap(map)
			return nil
		} catch {
			return error.localizedDescription
		}
	}

	var body: some View {
		HStack(spacing: 0) {
			VStack(alignment: .leading, spacing: 12) {
				TextField("Scenario name", text: $map.name)
					.textFieldStyle(.roundedBorder)
					.font(.headline)
					.padding(.horizontal, 12)
				List(selection: $brush) {
					ForEach(ScenarioMap.Tile.allCases, id: \.self) { tile in
						HStack(spacing: 10) {
							RoundedRectangle(cornerRadius: 4)
								.fill(tile.color)
								.overlay(RoundedRectangle(cornerRadius: 4).stroke(.black.opacity(0.16)))
								.frame(width: 24, height: 18)
							Text(tile.label)
						}
						.tag(tile)
					}
				}
				.listStyle(.sidebar)
				Divider()
				Group {
					if let problem {
						Label(problem, systemImage: "exclamationmark.triangle")
							.foregroundStyle(.orange)
					} else {
						Label("Ready to play", systemImage: "checkmark.circle")
							.foregroundStyle(.green)
					}
				}
				.fixedSize(horizontal: false, vertical: true)
				.frame(minHeight: 50, alignment: .top)
				.padding(.horizontal, 14)
			}
			.frame(width: 212)
			.padding(.vertical)
			.background(.bar)
			Divider()
			MapBoard(map: $map, brush: brush, showGrid: showGrid)
				.padding(18)
		}
		.frame(minWidth: 820, minHeight: 640)
		.toolbar {
			Toggle("Grid", systemImage: "grid", isOn: $showGrid)
		}
	}
}
