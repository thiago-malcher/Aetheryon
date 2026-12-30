import AppKit
import RealityKit
import Combine
import ImageIO
import Metal

typealias V = SIMD3<Float>

@MainActor final class Atelier: NSObject, NSApplicationDelegate {
    let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    let stage = AnchorEntity(world: .zero)
    let camera = PerspectiveCamera()
    let key = DirectionalLight()
    let rim = DirectionalLight()
    var view: ARView!
    var window: NSWindow!
    var world = Entity()
    var actor: Entity?
    var walker: Entity?
    var river: Entity?
    var lamps: [(PointLight, Float)] = []
    var waters: [(Entity, V)] = []
    var tick: Cancellable?
    var t: Float = 0
    var keys = Set<UInt16>()
    let play = CommandLine.arguments.contains("--play")
    var night = false
    var current = ""
    var pending: [String] = []
    var target: V = .zero
    var offset: V = .zero
    var stageMode = false
    var environmentMaps: [Bool:EnvironmentResource] = [:]
    var routeSeconds: Float = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        let rect = NSRect(x: 0, y: 0, width: 1920, height: 1080)
        window = NSWindow(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
        window.title = "Valdren • Atelier 032C • Arte provisória"
        view = ARView(frame: rect)
        window.contentView = view
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        print("METAL", MTLCreateSystemDefaultDevice()?.name ?? "?")
        camera.camera.fieldOfViewInDegrees = 32
        key.look(at: .zero, from: [-4,7,6],relativeTo:nil)
        rim.look(at: .zero, from: [3,4,-2],relativeTo:nil)
        key.shadow = .init(maximumDistance: 24, depthBias: 0.6)
        for e in [world,key,rim,camera] {stage.addChild(e)}
        view.scene.addAnchor(stage)
        tick = view.scene.subscribe(to: SceneEvents.Update.self) { [weak self] event in
            self?.update(Float(event.deltaTime))
        }
        NSEvent.addLocalMonitorForEvents(matching: [.keyDown,.keyUp]) { [weak self] e in
            guard let self else {return e}
            if e.type == .keyDown {
                if e.keyCode == 53 {NSApp.terminate(nil)}
                if e.keyCode == 45 && !e.isARepeat {self.light(!self.night)}
                self.keys.insert(e.keyCode)
            } else {self.keys.remove(e.keyCode)}
            return nil
        }
        let heroes = ["A","B","C"].flatMap { id in ["frente","perfil","costas","rosto","movimento"].map { id+"-"+$0 } }
        let props = "marcha peitoral ombreira bracadeiras luvas calcas botas cinto capa espada escudo escudo-verso broquel lanterna eter braseiro braseiro-chama bau barril fonte casa bosque dia noite agua percurso".components(separatedBy:" ")
        pending = play ? ["dia"] : heroes+props
        if let i = CommandLine.arguments.firstIndex(of:"--only") {
            pending = Array(CommandLine.arguments.dropFirst(i+1))
        }
        Task {
            if pending.contains(where: {["dia","noite","agua","percurso"].contains($0)}) {
                for dark in [false,true] {
                    let file = dark ? "valdren_night_cc0.hdr" : "valdren_day_cc0.hdr"
                    let path = root.appendingPathComponent("Assets/Lighting/"+file)
                    guard let src=CGImageSourceCreateWithURL(path as CFURL,nil),
                          let img=CGImageSourceCreateImageAtIndex(src,0,nil),
                          let env=try? await EnvironmentResource(equirectangular:img) else {exit(4)}
                    environmentMaps[dark]=env
                    print("HDR",file)
                }
            }
            next()
        }
    }
    func light(_ dark: Bool) {
        night=dark
        view.environment.background = .color(dark ? NSColor(red:0.055,green:0.1,blue:0.2,alpha:1) : NSColor(red:0.56,green:0.63,blue:0.7,alpha:1))
        if stageMode {view.environment.lighting.resource = environmentMaps[dark]}
        view.environment.lighting.intensityExponent = dark ? -0.64 : -0.5
        key.light.color = dark ? NSColor(red:0.54,green:0.72,blue:1,alpha:1) : NSColor(red:1,green:0.91,blue:0.8,alpha:1)
        key.light.intensity = dark ? 1930 : 3400
        rim.light.intensity = dark ? 1100 : 2000
        rim.light.color = NSColor(red:0.68,green:0.84,blue:1,alpha:1)
    }
    func update(_ dt: Float) {
        let previous=Int(t*24)
        t += dt
        if previous != Int(t*24) {
            for (i,e) in tongues.enumerated() {
                e.model?.materials=[fireFrames[(Int(t*24)+i*5)%fireFrames.count]]
                e.scale.y=1+0.14*sin(8*t+Float(i))
            }
        }
        for (l,w) in lamps {l.light.intensity=w*(night ? 3.8:1)*(1+0.12*sin(t*12)+0.06*sin(t*19))}
        river?.position.z = 0.54*sin(t*0.58)
        for (i,p) in waters.enumerated() {
            p.0.position.y=p.1.y+0.005*sin(t*3+Float(i))
            if p.0.name.contains("Espuma") {p.0.scale.y=1+0.013*sin(t*4+Float(i))}
        }
        let route = current=="percurso"
        guard play || route,let actor else{return}
        if route {
            routeSeconds += min(dt,0.05)
            keys = routeSeconds<1.15 ? [2] : [13]
        }
        let x:Float=(keys.contains(2) ? 1:0)-(keys.contains(0) ? 1:0)
        let z:Float=(keys.contains(1) ? 1:0)-(keys.contains(13) ? 1:0)
        actor.isEnabled = x==0 && z==0
        walker?.isEnabled = !actor.isEnabled
        if x==0 && z==0{return}
        let delta=simd_normalize(V(x+z,0,z-x))
        let n=actor.position+delta*min(dt,0.05)*1.65
        if abs(n.x)<4.1 && n.z > -1.45 && n.z<4 && simd_distance(n,[2.3,0,0.5])>1.55 && simd_distance(n,[-2.3,0,0.15])>0.81 {
            actor.position=n
            actor.orientation=simd_quatf(angle: atan2(delta.x,delta.z),axis:[0,1,0])
            walker?.orientation=actor.orientation
            walker?.position=[n.x,0,n.z]
            aim(n+[0,1,0],route ? 7:13,40,route ? 22:34)
        }
    }
    func aim(_ center: V, _ distance: Float, _ yaw: Float, _ pitch: Float) {
        let a=yaw*Float.pi/180, b=pitch*Float.pi/180
        target=center
        offset=distance*V(sin(a)*cos(b),sin(b),cos(a)*cos(b))
        camera.look(at:center,from:center+offset,relativeTo:nil)
    }
    // Campos de opacidade animados e partículas. Uma sequência compartilhada por cena.
    var fireFrames: [UnlitMaterial] = []
    var tongues: [ModelEntity] = []
    func buildFire() throws {
        guard fireFrames.isEmpty else {return}
        let w=96,h=160
        for k in 0..<16 {
            var pixels=[UInt8](repeating:0,count:w*h*4)
            let t=Float(k)*Float.pi/8
            for j in 0..<h {
                let y=1-Float(j)/Float(h)
                for i in 0..<w {
                    let x=2*Float(i)/Float(w)-1
                    let curl=0.18*y*sin(9*y-t)+0.12*y*sin(16*y-2*t)
                    let noise=0.075*sin(17*x+11*y-2*t)+0.048*cos(31*x-9*y+3*t)
                    let breadth=0.57*pow(1-y,0.72)*min(1,y*12)
                    let energy=breadth-abs(x+curl)+noise-0.11*y
                    let alpha=max(0,min(1,5*energy))*min(1,y*25)
                    let heat=min(1,max(0,1.95*energy+0.18*(1-y)))
                    let p=(j*w+i)*4
                    pixels[p]=UInt8(255*alpha)
                    pixels[p+1]=UInt8(255*alpha*(0.14+heat*0.81))
                    pixels[p+2]=UInt8(120*alpha*heat*heat)
                    pixels[p+3]=UInt8(255*alpha)
                }
            }
            let provider=CGDataProvider(data:Data(pixels) as CFData)!
            let image=CGImage(width:w,height:h,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGBitmapInfo(rawValue:CGImageAlphaInfo.premultipliedLast.rawValue),provider:provider,decode:nil,shouldInterpolate:true,intent:.defaultIntent)!
            let texture=try TextureResource(image:image,options:.init(semantic:.color))
            var mat=UnlitMaterial()
            mat.color = .init(tint:.white,texture:.init(texture))
            mat.blending = .transparent(opacity:.init(floatLiteral:0.87))
            mat.faceCulling = .none
            fireFrames.append(mat)
        }
    }
    func flame(_ p: V, scale:Float, magic:Bool=false) {
        let point=PointLight()
        point.position=p
        point.light.attenuationRadius=3.7*scale
        point.light.color=magic ? NSColor.cyan : NSColor(red:1,green:0.43,blue:0.09,alpha:1)
        lamps.append((point,345*scale))
        world.addChild(point)
        guard !magic else{return}
        for i in 0..<3 where !fireFrames.isEmpty {
            let sheet=ModelEntity(mesh:.generatePlane(width:0.136*scale,height:0.226*scale),materials:[fireFrames[0]])
            sheet.position=p+[0,0.054*scale,0]
            sheet.orientation=simd_quatf(angle:Float(i)*Float.pi/3,axis:[0,1,0])
            tongues.append(sheet)
            world.addChild(sheet)
        }
        for i in 1...2 {
            let e=Entity()
            e.position=p-[0,0.054*scale,0]
            var fire=ParticleEmitterComponent()
            fire.emitterShape = .sphere
            fire.emitterShapeSize=V(repeating:(i==2 ? 0.064:0.028)*scale)
            fire.speed=(i==2 ? 0.12:0.025)*scale
            fire.mainEmitter.birthRate=i==2 ? 14:34
            fire.mainEmitter.lifeSpan=i==2 ? 0.84:0.43
            fire.mainEmitter.size=(i==2 ? 0.009:(i==0 ? 0.064:0.032))*scale
            fire.mainEmitter.acceleration=V(0,1.68,0)*scale
            let from=NSColor(red:1,green:i==0 ? 0.35:0.82,blue:0.08,alpha:0.82)
            let to=NSColor(red:1,green:0.09,blue:0.012,alpha:0)
            fire.mainEmitter.color = .evolving(start:.single(from),end:.single(to))
            e.components.set(fire)
            world.addChild(e)
        }
    }
    @discardableResult func put(_ id:String,_ pos:V = .zero,_ angle:Float=0) throws -> Entity {
        let model=try Entity.load(contentsOf:root.appendingPathComponent("Assets/Models/Art032C/"+id+".usdz"))
        let holder=Entity()
        holder.addChild(model)
        holder.position=pos
        holder.orientation=simd_quatf(angle:angle,axis:[0,1,0])
        world.addChild(holder)
        var components=0
        var clips=0
        func visit(_ e:Entity) {
            if var component=e.components[ModelComponent.self] {
                components+=1
                if ["A","B","C","marcha","lanterna"].contains(id) {
                    component.materials = component.materials.map { input -> any RealityKit.Material in
                        guard var m=input as? PhysicallyBasedMaterial else {return input}
                        let name=(m.name ?? "").lowercased()
                        print("PBR",name,m.metallic.scale,m.roughness.scale)
                        if name.contains("vidro") {
                            m.writesDepth=false
                            m.blending = .transparent(opacity:.init(floatLiteral:0.13))
                        }
                        if name.contains("superhero") {
                            m.metallic = .init(floatLiteral: 0)
                            m.roughness = .init(floatLiteral: 0.72)
                        }
                        if name.contains("turfa") || name.contains("galao") || name.contains("gal__o") {
                            m.faceCulling = .none
                        }
                        return m
                    }
                    e.components.set(component)
                }
            }
            if id=="fonte" && (e.name.hasPrefix("Ondas") || e.name.hasPrefix("Espuma")) {waters.append((e,e.position))}
            if let a=e.availableAnimations.first,clips==0 {
                clips+=1
                let c=e.playAnimation(a.repeat(),transitionDuration:0,startsPaused: !stageMode && !current.hasSuffix("movimento"))
                if !stageMode && !current.hasSuffix("movimento") {c.time=id=="marcha" ? 7.0/30.0:0}
            }
            for child in e.children {visit(child)}
        }
        visit(model)
        print("MODEL",id,components,"CLIPS",clips,"EXTENTS",holder.visualBounds(relativeTo:holder).extents)
        switch id {
        case "lanterna":flame(pos+[0,0.243,0],scale:1)
        case "braseiro":flame(pos+[0,0.82,0],scale:3.35)
        case "eter":flame(pos+[0,0.29,0],scale:1,magic:true)
        case "rio":river=holder
        default:break
        }
        return holder
    }
    func loadStage() throws {
        try put("piso")
        try put("jardim")
        try put("casa",[0,0,-4.5])
        try put("bosque",[-4.65,0,-1.8])
        try put("bosque",[4.55,0,-3.8],1.4)
        try put("fonte",[2.3,0,0.5])
        try put("margem",[5.18,0,0])
        try put("rio",[4.75,0.061,0])
        try put("braseiro",[-2.3,0,0.15])
        try put("barril",[-1.55,0,-1.95])
        try put("lanterna",[-1.55,0.9,-1.95])
        try put("bau",[1.58,0,-1.88],-0.46)
        try put("barril",[3.97,0,1.86])
        try put("eter",[3.97,0.9,1.86])
        actor=try put("A",[0,-0.025,1.15],0.6)
        if play || current=="percurso" || pending.contains("percurso") {
            walker=try put("marcha",[0,0,1.15],0.6)
            walker?.isEnabled=false
        }
    }
    func next() {
        guard !pending.isEmpty else {NSApp.terminate(nil);return}
        current=pending.removeFirst()
        let isWorld=["dia","noite","agua","percurso"].contains(current)
        let reuse=stageMode && isWorld
        stageMode=isWorld
        if !reuse {
            world.removeFromParent()
            tongues=[];lamps=[];waters=[];actor=nil;river=nil
            world=Entity()
            stage.addChild(world)
        }
        light(current=="noite")
        do {
            try buildFire()
            if isWorld {
                if !reuse {try loadStage()}
                if current=="percurso" {
                    walker?.isEnabled=true
                    actor?.isEnabled=false
                    aim([0,1,1.15],6,36,20)
                } else if current=="agua" {aim([4.68,0.3,0.3],8,52,34)}
                else {aim([0,1.42,-0.8],16,35,32)}
            } else {
                let id=String(current.split(separator:"-")[0])
                let model=try put(id)
                if ["A","B","C","marcha"].contains(id) {
                    if id=="marcha" {aim([0,0.95,0],3.85,-55,5)}
                    else if current.hasSuffix("rosto") {aim([-0.045,id=="B" ? 1.65:1.70,0.063],0.75,-20,3)}
                    else {aim([0,0.95,0],3.85,current.hasSuffix("perfil") ? -90:(current.hasSuffix("costas") ? 180:0),5)}
                } else {
                    let b=model.visualBounds(relativeTo:model)
                    let size=max(b.extents.y,max(b.extents.x,b.extents.z)*0.78)
                    if id=="braseiro" {aim([0,0.74,0],3.15,24,10)}
                    else if id=="lanterna" {aim([0,0.36,0],1.67,17,6)}
                    else {aim(b.center,max(0.5,2.45*size),current.hasSuffix("verso") ? 204:22,id=="fonte" ? 29:14)}
                }
            }
        } catch {print("LOAD ERROR",current,error);exit(1)}
        if play {return}
        DispatchQueue.main.asyncAfter(deadline:.now()+(isWorld ? 1.8:0.85)) {
            self.view.snapshot(saveToHDR:false) { image in
                guard let bytes=image?.tiffRepresentation,let rep=NSBitmapImageRep(data:bytes),
                      let png=rep.representation(using:.png,properties:[:]) else {exit(2)}
                let out=self.root.appendingPathComponent("Documentation/Captures/F032C/realitykit/"+self.current+".png")
                do {try png.write(to:out)} catch {print(error);exit(3)}
                if self.current=="percurso",let a=self.actor {print("MOVE",a.position,self.routeSeconds)}
                print("SHOT",self.current,rep.pixelsWide,rep.pixelsHigh)
                fflush(stdout)
                DispatchQueue.main.async {self.next()}
            }
        }
    }
}
let app=NSApplication.shared
let atelier=Atelier()
app.setActivationPolicy(.regular)
app.delegate=atelier
app.run()
