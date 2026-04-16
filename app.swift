import SwiftUI
import AVFoundation

@main
struct FloatingCameraApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        MenuBarExtra("FloatMe", systemImage: "macwindow.badge.plus") {
            AppMenu()
        }
    }
}

struct AppMenu: View {
    @AppStorage("blurEdges") var blurEdges: Bool = false
    
    var body: some View {
        Toggle("Gaussian Blur Edges", isOn: $blurEdges)
        Divider()
        Button("Quit FloatMe") {
            NSApplication.shared.terminate(nil)
        }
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
        let windowSize: CGFloat = 200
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
    
    var body: some View {
        CameraPreview(captureSession: captureSession)
            .frame(width: 200, height: 200)
            .mask(
                Group {
                    if blurEdges {
                        RadialGradient(gradient: Gradient(colors: [.black, .black, .clear]), center: .center, startRadius: 75, endRadius: 100)
                    } else {
                        Circle()
                    }
                }
            )
            .overlay(
                Group {
                    if !blurEdges {
                        Circle().stroke(Color.gray.opacity(0.3), lineWidth: 2)
                    }
                }
            )
            .shadow(radius: blurEdges ? 0 : 10)
            .contextMenu {
                Button("Quit FloatMe") {
                    NSApplication.shared.terminate(nil)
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
        layer.cornerRadius = 100
        layer.masksToBounds = true
        return layer
    }
}

struct CameraPreview: NSViewRepresentable {
    var captureSession: AVCaptureSession
    
    func makeNSView(context: Context) -> VideoPreviewView {
        let view = VideoPreviewView()
        view.wantsLayer = true
        view.previewLayer.session = captureSession
        return view
    }
    
    func updateNSView(_ nsView: VideoPreviewView, context: Context) {
        nsView.previewLayer.session = captureSession
    }
}
