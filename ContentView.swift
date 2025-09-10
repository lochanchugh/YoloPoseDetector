//
//  ContentView.swift
//  YoloPoseDetector
//
//  Created by Lochan on 10/09/25.
//


import SwiftUI
import YOLO

struct CleanPoseCamera: UIViewRepresentable {
    var onPoseDetected: (([Keypoints]) -> Void)?
    
    var confidenceThreshold: Double = 0.75
    var iouThreshold: Double = 0.45
    var maxPeople: Int = 1
    
    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        let yoloView = YOLOView(
            frame: .zero,
            modelPathOrName: "yolo11n_pose",
            task: .pose
        )
        
        // Set ourselves as the delegate to receive pose data
        yoloView.delegate = context.coordinator
        
        applyCustomParameters(to: yoloView)
        
        yoloView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(yoloView)
        
        NSLayoutConstraint.activate([
            yoloView.topAnchor.constraint(equalTo: container.topAnchor),
            yoloView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            yoloView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            yoloView.trailingAnchor.constraint(equalTo: container.trailingAnchor)
        ])
        
        // Hide UI controls
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.hideAllUI(in: yoloView)
        }
        
        return container
    }
    
    func updateUIView(_ uiView: UIView, context: Context) {
        guard let yoloView = uiView.subviews.first as? YOLOView else { return }
        hideAllUI(in: yoloView)
        
        // Update the delegate if needed
        yoloView.delegate = context.coordinator
        
        applyCustomParameters(to: yoloView)
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(
            onPoseDetected: onPoseDetected,
            confidenceThreshold: confidenceThreshold,
            iouThreshold: iouThreshold,
            maxPeople: maxPeople
        )
    }
    
    private func applyCustomParameters(to yoloView: YOLOView) {
        yoloView.sliderConf.value = Float(confidenceThreshold)
        yoloView.sliderIoU.value = Float(iouThreshold)
        yoloView.sliderNumItems.value = Float(maxPeople)
        
    }
    
    private func hideAllUI(in yoloView: YOLOView) {
        // Hide all UI controls
        yoloView.labelName.isHidden = true
        yoloView.labelFPS.isHidden = true
        yoloView.labelSliderNumItems.isHidden = true
        yoloView.sliderNumItems.isHidden = true
        yoloView.labelSliderConf.isHidden = true
        yoloView.sliderConf.isHidden = true
        yoloView.labelSliderIoU.isHidden = true
        yoloView.sliderIoU.isHidden = true
        yoloView.labelZoom.isHidden = true
        yoloView.activityIndicator.isHidden = true
        yoloView.playButton.isHidden = true
        yoloView.pauseButton.isHidden = true
        yoloView.switchCameraButton.isHidden = true
        yoloView.shareButton.isHidden = true
        yoloView.toolbar.isHidden = true
    }
    
    class Coordinator: NSObject, YOLOViewDelegate {
        var onPoseDetected: (([Keypoints]) -> Void)?
        var confidenceThreshold: Double
        var iouThreshold: Double
        var maxPeople: Int
        
        init(onPoseDetected: (([Keypoints]) -> Void)?,
             confidenceThreshold: Double = 0.25,
             iouThreshold: Double = 0.45,
             maxPeople: Int = 30) {
            self.onPoseDetected = onPoseDetected
            self.confidenceThreshold = confidenceThreshold
            self.iouThreshold = iouThreshold
            self.maxPeople = maxPeople
        }
        
        // Delegate method for receiving results
        func yoloView(_ view: YOLOView, didReceiveResult result: YOLOResult) {
            let keypointsList = result.keypointsList
            
            let filteredKeypoints = Array(keypointsList.prefix(maxPeople))
            
            if !filteredKeypoints.isEmpty {
                onPoseDetected?(filteredKeypoints)
                printPoseData(filteredKeypoints)
            }
        }
        
        // Delegate method for performance metrics (optional)
        func yoloView(_ view: YOLOView, didUpdatePerformance fps: Double, inferenceTime: Double) {
        }
        
        private func printPoseData(_ keypointsList: [Keypoints]) {
            for (personIndex, keypoints) in keypointsList.enumerated() {
                print("\n=== Person \(personIndex + 1) ===")
                
                print("Normalized coordinates (xyn):")
                for (pointIndex, point) in keypoints.xyn.enumerated() {
                    print("  Point \(pointIndex): x=\(String(format: "%.3f", point.x)), y=\(String(format: "%.3f", point.y))")
                }
                
                if !keypoints.xy.isEmpty {
                    print("Absolute coordinates (xy):")
                    for (pointIndex, point) in keypoints.xy.enumerated() {
                        print("  Point \(pointIndex): x=\(String(format: "%.1f", point.x)), y=\(String(format: "%.1f", point.y))")
                    }
                }
                
                print("Confidence scores:")
                for (pointIndex, confidence) in keypoints.conf.enumerated() {
                    print("  Point \(pointIndex): conf=\(String(format: "%.3f", confidence))")
                }
            }
        }
    }
}

struct ContentView: View {
    @State private var poseData: [Keypoints] = []
    @State private var peopleCount: Int = 0
    @State private var keypointsCount: Int = 0
    
    @State private var confidenceThreshold: Double = 0.75
    @State private var iouThreshold: Double = 0.45
    @State private var maxPeople: Int = 1
    
    var body: some View {
        ZStack {
            CleanPoseCamera(
                onPoseDetected: { keypoints in
                    self.poseData = keypoints
                    self.peopleCount = keypoints.count
                    self.keypointsCount = keypoints.first?.xy.count ?? 0
                    
                    if !keypoints.isEmpty, let firstPerson = keypoints.first {
                        print("First person has \(firstPerson.xy.count) keypoints")
                        
                        // Access specific keypoints
                        if let nose = firstPerson.xy[safe: 0] {
                            print("Nose position: x=\(nose.x), y=\(nose.y)")
                        }
                        if let leftShoulder = firstPerson.xy[safe: 5] {
                            print("Left shoulder: x=\(leftShoulder.x), y=\(leftShoulder.y)")
                        }
                    }
                },
                confidenceThreshold: confidenceThreshold,
                iouThreshold: iouThreshold,
                maxPeople: maxPeople
            )
            .ignoresSafeArea()
            
   
        }
    }
}

// Extension to access specific body parts
extension Array {
    subscript(safe index: Int) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}

#Preview {
    ContentView()
}
