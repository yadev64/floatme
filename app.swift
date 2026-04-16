import SwiftUI
import AVFoundation

@main
struct FloatingCameraApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        MenuBarExtra("FloatMe", systemImage: "macwindow.badge.plus") {
            AppMenu()
        }
        Window("FloatMe Preferences", id: "settings") { 
            SettingsView() 
        }
        .windowResizability(.contentSize)
    }
}

struct AppMenu: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button("Preferences...") {
            openWindow(id: "settings")
            NSApp.activate(ignoringOtherApps: true)
        }
        Divider()
        Button("Quit FloatMe") {
            NSApplication.shared.terminate(nil)
        }
    }
}

struct SettingsView: View {
    @AppStorage("blurEdges") var blurEdges: Bool = false
    @AppStorage("blurIntensity") var blurIntensity: Double = 15.0
    @AppStorage("circleSize") var circleSize: Double = 200.0
    @AppStorage("mirrorCamera") var mirrorCamera: Bool = false
    @AppStorage("cameraOpacity") var cameraOpacity: Double = 1.0
    @AppStorage("borderThickness") var borderThickness: Double = 2.0

    var body: some View {
        Form {
            Section(header: Text("Appearance").font(.headline)) {
                Slider(value: $circleSize, in: 100...800, step: 10) {
                    Text("Circle Size")
                }
                Slider(value: $cameraOpacity, in: 0.1...1.0, step: 0.05) {
                    Text("Opacity")
                }
            }
            Divider()
            Section(header: Text("Video Feed").font(.headline)) {
                Toggle("Mirror Camera", isOn: $mirrorCamera)
                Toggle("Gaussian Blur Edges", isOn: $blurEdges)
                if blurEdges {
                    Slider(value: $blurIntensity, in: 1...100, step: 1) {
                        Text("Feather Radius")
                    }
                }
            }
            Divider()
            Section(header: Text("Styling").font(.headline)) {
                if !blurEdges {
                    Slider(value: $borderThickness, in: 0...10, step: 0.5) {
                        Text("Border Stroke")
                    }
                }
            }
        }
        .padding(20)
        .frame(width: 350, height: 400)
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        let captureSession = AVCaptureSession()
        captureSession.sessionPreset = .high
        
        let defaultCamera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) ?? AVCaptureDevice.default(for: .video)
        
        guard let camera = defaultCamera,
              let input = try? AVCaptureDeviceInput(device: camera) else {
            try? "Cannot access camera. defaultCamera was nil.".write(to: URL(fileURLWithPath: "/Users/yadevjayachandran/Desktop/floatme_error.log"), atomically: true, encoding: .utf8)
            return
        }
        
        if captureSession.canAddInput(input) {
            captureSession.addInput(input)
        }
        
        // Setup Window
        let initialSize = UserDefaults.standard.double(forKey: "circleSize")
        let windowSize: CGFloat = initialSize > 0 ? CGFloat(initialSize) : 200.0
        let padding: CGFloat = 20
        
        window = NSWindow(
            contentRect: NSRect(x: padding, y: padding, width: windowSize, height: windowSize),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        
        window.isOpaque = false
        window.backgroundColor = .clear
        window.level = .screenSaver
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        window.isMovableByWindowBackground = true
        
        let hostingView = NSHostingView(rootView: CameraPreviewView(captureSession: captureSession))
        window.contentView = hostingView
        window.makeKeyAndOrderFront(nil)
        
        AVCaptureDevice.requestAccess(for: .video) { granted in
            if granted {
                DispatchQueue.global(qos: .userInitiated).async {
                    captureSession.startRunning()
                    if captureSession.isRunning {
                         try? "Camera is running successfully!".write(to: URL(fileURLWithPath: "/Users/yadevjayachandran/Desktop/floatme_success.log"), atomically: true, encoding: .utf8)
                    }
                }
            } else {
                try? "Camera access denied.".write(to: URL(fileURLWithPath: "/Users/yadevjayachandran/Desktop/floatme_error.log"), atomically: true, encoding: .utf8)
            }
        }
    }
}

struct CameraPreviewView: View {
    var captureSession: AVCaptureSession
    @AppStorage("blurEdges") var blurEdges: Bool = false
    @AppStorage("blurIntensity") var blurIntensity: Double = 15.0
    @AppStorage("circleSize") var circleSize: Double = 200.0
    @AppStorage("cameraOpacity") var cameraOpacity: Double = 1.0
    @AppStorage("borderThickness") var borderThickness: Double = 2.0
    
    var body: some View {
        CameraPreview(captureSession: captureSession)
            .frame(width: circleSize, height: circleSize)
            .opacity(cameraOpacity)
            .clipShape(Circle())
            .mask(
                Group {
                    if blurEdges {
                        RadialGradient(gradient: Gradient(colors: [.black, .black, .clear]), center: .center, startRadius: (circleSize / 2) - blurIntensity, endRadius: circleSize / 2)
                    } else {
                        Circle()
                    }
                }
            )
            .overlay(
                Group {
                    if !blurEdges {
                        Circle().stroke(Color.gray.opacity(0.3), lineWidth: borderThickness)
                    }
                }
            )
            .shadow(radius: blurEdges ? 0 : 10)
            .contextMenu {
                Button("Quit FloatMe") {
                    NSApplication.shared.terminate(nil)
                }
            }
            .onChange(of: circleSize) { newSize in
                if let window = NSApplication.shared.windows.first(where: { $0.styleMask.contains(.borderless) }) {
                    var frame = window.frame
                    let widthDiff = newSize - frame.width
                    let heightDiff = newSize - frame.height
                    frame.origin.x -= widthDiff / 2
                    frame.origin.y -= heightDiff / 2
                    frame.size.width = newSize
                    frame.size.height = newSize
                    window.setFrame(frame, display: true, animate: false)
                }
            }
    }
}

class VideoPreviewView: NSView {
    var previewLayer: AVCaptureVideoPreviewLayer {
        return layer as! AVCaptureVideoPreviewLayer
    }

    override func makeBackingLayer() -> CALayer {
        let layer = AVCaptureVideoPreviewLayer()
        layer.videoGravity = .resizeAspectFill
        layer.backgroundColor = NSColor.black.cgColor
        return layer
    }
}

struct CameraPreview: NSViewRepresentable {
    var captureSession: AVCaptureSession
    @AppStorage("mirrorCamera") var mirrorCamera: Bool = false
    
    func makeNSView(context: Context) -> VideoPreviewView {
        let view = VideoPreviewView()
        view.wantsLayer = true
        view.previewLayer.session = captureSession
        return view
    }
    
    func updateNSView(_ nsView: VideoPreviewView, context: Context) {
        nsView.previewLayer.session = captureSession
        
        if let connection = nsView.previewLayer.connection, connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = mirrorCamera
        }
    }
}
