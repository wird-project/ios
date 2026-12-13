import SwiftUI
import UIKit

/// What the page's letters and lines are drawn in.
struct PageInk {
    let text: UIColor
    let read: UIColor

    init(on colour: GroundColour?) {
        if let colour {
            text = UIColor(colour.text)
            read = UIColor(colour.read)
        } else {
            text = .label
            read = .secondaryLabel
        }
    }
}
