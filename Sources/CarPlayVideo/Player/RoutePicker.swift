import AVKit
import SwiftUI
import UIKit

/// SwiftUI wrapper around AVRoutePickerView. iOS surfaces a compatible CarPlay
/// display in this picker automatically on iOS 26.4+ when the car has opted
/// into "AirPlay video in the car".
struct RoutePicker: UIViewRepresentable {
    var tint: UIColor = .label

    func makeUIView(context: Context) -> AVRoutePickerView {
        let view = AVRoutePickerView()
        view.tintColor = tint
        view.activeTintColor = .systemBlue
        view.prioritizesVideoDevices = true
        return view
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {
        uiView.tintColor = tint
    }
}
