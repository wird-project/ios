import SwiftUI
import UIKit

extension LocationProvider {
    /// The way to location: iPhone's own question, or iPhone Settings where it was refused.
    var wayOut: LocalizedStringKey { authorization == .denied ? "Open iPhone Settings" : "Turn On Location" }

    /// Asks for access, or opens iPhone Settings where it was refused.
    func turnOn(_ openURL: OpenURLAction) {
        if authorization == .denied, let settings = URL(string: UIApplication.openSettingsURLString) {
            openURL(settings)
        } else {
            requestAccess()
        }
    }
}
