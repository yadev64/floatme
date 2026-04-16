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
    
    @AppStorage("videoZoom") var videoZoom: Double = 1.0
    @AppStorage("grayScale") var grayScale: Bool = false
    @AppStorage("ghostMode") var ghostMode: Bool = false

    var body: some View {
        TabView {
            VStack(alignment: .leading, spacing: 20) {
                settingRow(icon: "circle.circle", title: "Circle Diameter", value: String(format: "%.0f px", circleSize)) {
                    Slider(value: $circleSize, in: 100...800, step: 10)
                }
                settingRow(icon: "eye.slash", title: "Camera Opacity", value: String(format: "%.0f%%", cameraOpacity * 100)) {
                    Slider(value: $cameraOpacity, in: 0.1...1.0, step: 0.05)
                }
                if !blurEdges {
                    settingRow(icon: "lineweight", title: "Border Stroke", value: String(format: "%.1f px", borderThickness)) {
                        Slider(value: $borderThickness, in: 0...10, step: 0.5)
                    }
                }
                Spacer()
            }
            .padding(25)
            .tabItem { Label("Appearance", systemImage: "paintbrush") }
            
            VStack(alignment: .leading, spacing: 18) {
                Toggle(isOn: $mirrorCamera) {
                    Label("Mirror Camera Feed", systemImage: "arrow.left.and.right.righttriangle.left.righttriangle.right")
                }.toggleStyle(.switch)
                
                Toggle(isOn: $grayScale) {
                    Label("Grayscale Filter (Studio Mono)", systemImage: "camera.filters")
                }.toggleStyle(.switch)
                
                settingRow(icon: "plus.magnifyingglass", title: "Magnification Zoom", value: String(format: "%.1fx", videoZoom)) {
                    Slider(value: $videoZoom, in: 1.0...3.0, step: 0.1)
                }
                
                Divider()
                Toggle(isOn: $blurEdges) {
                    Label("Gaussian Blur Masking", systemImage: "drop")
                }.toggleStyle(.switch)
                
                if blurEdges {
                    settingRow(icon: "scribble", title: "Feather Intensity", value: String(format: "%.0f px", blurIntensity)) {
                        Slider(value: $blurIntensity, in: 1...100, step: 1)
                    }
                }
                Spacer()
            }
            .padding(25)
            .tabItem { Label("Video", systemImage: "video") }
            
            VStack(alignment: .leading, spacing: 20) {
                Toggle(isOn: $ghostMode) {
                    Label("Ghost Mode (Click-Through)", systemImage: "ghost")
                }.toggleStyle(.switch)
                
                Text("When Ghost Mode is enabled, the camera circle becomes transparent to your mouse. Clicks will pass right through to your desktop. You must disable this preference to drag the window again!")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
            }
            .padding(25)
            .tabItem { Label("Behavior", systemImage: "gearshape") }
        }
        .frame(width: 480, height: 380)
    }
    
    func settingRow<Content: View>(icon: String, title: String, value: String, @ViewBuilder content: @escaping () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Image(systemName: icon).foregroundColor(.blue).frame(width: 20)
                Text(title).fontWeight(.medium)
                Spacer()
                Text(value).foregroundColor(.secondary).font(.callout)
            }
            content()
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
        let isGhost = UserDefaults.standard.bool(forKey: "ghostMode")
        window.ignoresMouseEvents = isGhost
        window.isMovableByWindowBackground = !isGhost
        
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
    
    @AppStorage("videoZoom") var videoZoom: Double = 1.0
    @AppStorage("grayScale") var grayScale: Bool = false
    @AppStorage("ghostMode") var ghostMode: Bool = false
    
    var body: some View {
        CameraPreview(captureSession: captureSession)
            .scaleEffect(videoZoom)
            .grayscale(grayScale ? 1.0 : 0.0)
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
            .onChange(of: ghostMode) { ghost in
                if let window = NSApplication.shared.windows.first(where: { $0.styleMask.contains(.borderless) }) {
                    window.ignoresMouseEvents = ghost
                    window.isMovableByWindowBackground = !ghost
                }
            }
            .onAppear {
                if let window = NSApplication.shared.windows.first(where: { $0.styleMask.contains(.borderless) }) {
                    window.ignoresMouseEvents = ghostMode
                    window.isMovableByWindowBackground = !ghostMode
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
