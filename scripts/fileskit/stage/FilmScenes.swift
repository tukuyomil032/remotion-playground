import GlassKit
import SwiftUI

/// One take: what is on screen when it begins, and what the hand does.
@MainActor
struct FilmScene {
    let duration: Double
    /// Second of the film the scene starts at, so the backdrop moves on from one scene to the next.
    let filmStart: Double
    let pointerStart: CGPoint
    var rehearsesToolbar = false
    let prepare: @MainActor (FilesModel) async -> Void
    let play: @MainActor (FilmHand) async -> Void

    static let all: [String: FilmScene] = [
        "views": views, "find": find, "work": work, "toolbar": toolbar,
    ]

    /// Drag the lens across the four views, then step through the photos.
    private static let views = FilmScene(
        duration: 8.8, filmStart: 0, pointerStart: CGPoint(x: 700, y: 560),
        prepare: { model in
            model.navigate(to: ["Photos"], recordHistory: false)
            // Loads the large pictures once, so the film never shows their placeholders.
            model.viewMode = .gallery
            for name in ["Night Sky.png", "Coast.png", "Dunes.png", "Red Ridge.png"] {
                model.selection = [name]
                try? await Task.sleep(for: .milliseconds(600))
            }
            model.viewMode = .columns
            model.selection = ["Night Sky.png"]
            try? await Task.sleep(for: .milliseconds(800))
            model.selection = []
            model.viewMode = .icons
            model.iconSize = 112
        },
        play: { hand in
            await hand.at(1.0)
            await hand.click("List", over: 0.7)
            await hand.at(2.7)
            await hand.click("Columns", over: 0.4)
            await hand.at(3.4)
            await hand.click("Night Sky.png", over: 0.5)
            await hand.at(5.0)
            await hand.click("Gallery", over: 0.6)
            await hand.at(6.0)
            for name in ["Coast.png", "Dunes.png", "Red Ridge.png"] {
                await hand.click(name, over: 0.4)
                await hand.wait(0.32)
            }
        })

    /// Group by kind, then type in the search field.
    private static let find = FilmScene(
        duration: 5.8, filmStart: 8.1, pointerStart: CGPoint(x: 620, y: 600),
        prepare: { model in
            model.viewMode = .icons
            model.iconSize = 64
        },
        play: { hand in
            await hand.at(0.8)
            await hand.press(hand.place(of: "Group")?.point, "Group", over: 0.6) {
                hand.model.grouping = .kind
            }
            await hand.at(2.7)
            await hand.click("Filter", over: 0.6)
            await hand.at(3.7)
            for letter in "re" {
                hand.model.filter.append(letter)
                await hand.wait(0.18)
            }
        })

    /// Zip a folder, put the archive in the Trash, and take that back.
    private static let work = FilmScene(
        duration: 8.0, filmStart: 13.2, pointerStart: CGPoint(x: 760, y: 640),
        prepare: { model in
            model.viewMode = .list
            ToolbarLayout.files.drop(GlassBarHover(dragged: "undo", target: "trash", placement: .after))
        },
        play: { hand in
            await hand.at(0.8)
            await hand.press(hand.row("Design"), "Design", over: 0.6) { hand.model.selection = ["Design"] }
            await hand.at(1.8)
            await hand.click("Compress", over: 0.6)
            await hand.at(4.1)
            await hand.click("Move to Trash", over: 0.5)
            await hand.at(5.9)
            await hand.click("Undo", over: 0.4)
        })

    /// Customize Toolbar…: two more buttons join the bar.
    private static let toolbar = FilmScene(
        duration: 6.4, filmStart: 21.1, pointerStart: CGPoint(x: 1040, y: 560), rehearsesToolbar: true,
        prepare: { model in
            model.viewMode = .icons
            model.iconSize = 64
        },
        play: { hand in
            await hand.at(0.7)
            hand.model.isCustomizingToolbar = true
            await hand.at(1.4)
            await hand.carry("quicklook", called: "Quick Look", beside: "gallery", called: "Gallery")
            await hand.at(3.5)
            await hand.carry("share", called: "Share", beside: "trash", called: "Move to Trash")
        })
}
