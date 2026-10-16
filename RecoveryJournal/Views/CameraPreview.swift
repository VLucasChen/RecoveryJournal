//
//  CameraPreview.swift
//  RecoveryJournal
//

import AVFoundation
import SwiftUI

struct CameraPreview: UIViewRepresentable {
    let controller: PoseCaptureController

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = controller.pipeline.session
        view.previewLayer.videoGravity = .resizeAspectFill
        controller.attach(view.previewLayer)
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) { }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass {
            AVCaptureVideoPreviewLayer.self
        }

        var previewLayer: AVCaptureVideoPreviewLayer {
            layer as! AVCaptureVideoPreviewLayer
        }
    }
}
