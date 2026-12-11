// Test only, not an app feature: ask Gemini to draw one pet photo as
// sprite poses, so we can judge the quality before building anything.
//
// Usage:
//   export GEMINI_API_KEY=...        (set it yourself in the terminal; never commit it)
//   swift scripts/ai-pet-test.swift <photo.jpg> <out-folder> [style]
//   style: pixel (default) or illust
//   GEMINI_MODEL overrides the model (default gemini-2.5-flash-image).
//
// It writes <pose>.png per pose plus report.txt (timings, errors).
// The photo is sent to Google's API. Nothing is stored by this script
// except the generated images in <out-folder>.

import Foundation

let args = CommandLine.arguments
guard args.count >= 3 else {
    print("usage: swift scripts/ai-pet-test.swift <photo> <out-folder> [pixel|illust]")
    exit(2)
}
guard let key = ProcessInfo.processInfo.environment["GEMINI_API_KEY"], !key.isEmpty else {
    print("GEMINI_API_KEY is not set. Run: export GEMINI_API_KEY=<your key>")
    exit(2)
}
let model = ProcessInfo.processInfo.environment["GEMINI_MODEL"] ?? "gemini-2.5-flash-image"
let photoURL = URL(fileURLWithPath: args[1])
let outDir = URL(fileURLWithPath: args[2], isDirectory: true)
let style = args.count > 3 ? args[3] : "pixel"

guard let photo = try? Data(contentsOf: photoURL) else {
    print("cannot read \(photoURL.path)"); exit(2)
}
try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
let mime = photoURL.pathExtension.lowercased() == "png" ? "image/png" : "image/jpeg"

let look = style == "illust"
    ? "a soft, cute hand-drawn illustration with clean outlines and gentle shading"
    : "48x48 pixel art with a dark 1-pixel outline, a limited palette and no anti-aliasing, scaled up with hard pixel edges"
let common = """
Draw the exact animal in this photo (same fur colours, markings, ear shape and \
eye colour) as \(look). Plain flat white background, whole body visible, \
side view facing right, no text, no shadow on the ground.
"""
let poses: [(String, String)] = [
    ("sit", "Pose: sitting calmly, tail curled around the paws."),
    ("walk1", "Pose: walking on all four legs, left front leg and right back leg forward."),
    ("walk2", "Pose: walking on all four legs, right front leg and left back leg forward."),
    ("hang", "Pose: hanging from the top edge of a thin grey bar with BOTH front paws gripping over the top of the bar, body and back legs dangling below."),
    ("sleep", "Pose: curled up asleep, eyes closed."),
]

struct Outcome { let pose: String; let ok: Bool; let note: String; let secs: Double }

func ask(_ prompt: String) -> (Data?, String) {
    var req = URLRequest(url: URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent")!)
    req.httpMethod = "POST"
    req.timeoutInterval = 120
    req.setValue("application/json", forHTTPHeaderField: "Content-Type")
    req.setValue(key, forHTTPHeaderField: "x-goog-api-key")
    let body: [String: Any] = [
        "contents": [["parts": [
            ["text": prompt],
            ["inline_data": ["mime_type": mime, "data": photo.base64EncodedString()]],
        ]]],
        "generationConfig": ["responseModalities": ["IMAGE", "TEXT"]],
    ]
    req.httpBody = try? JSONSerialization.data(withJSONObject: body)

    var result: (Data?, String) = (nil, "no answer")
    let done = DispatchSemaphore(value: 0)
    URLSession.shared.dataTask(with: req) { data, response, error in
        defer { done.signal() }
        if let error { result = (nil, "network: \(error.localizedDescription)"); return }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard let data, let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            result = (nil, "HTTP \(status), unreadable body"); return
        }
        if let err = json["error"] as? [String: Any] {
            result = (nil, "HTTP \(status): \(err["message"] as? String ?? "error")"); return
        }
        let parts = ((json["candidates"] as? [[String: Any]])?.first?["content"] as? [String: Any])?["parts"] as? [[String: Any]] ?? []
        for part in parts {
            let blob = (part["inlineData"] ?? part["inline_data"]) as? [String: Any]
            if let b64 = blob?["data"] as? String, let img = Data(base64Encoded: b64) {
                result = (img, "HTTP \(status)"); return
            }
        }
        let text = parts.compactMap { $0["text"] as? String }.joined(separator: " ")
        result = (nil, "HTTP \(status), no image. \(text.prefix(200))")
    }.resume()
    done.wait()
    return result
}

var outcomes: [Outcome] = []
for (name, pose) in poses {
    let start = Date()
    let (image, note) = ask(common + pose)
    let secs = Date().timeIntervalSince(start)
    if let image {
        try? image.write(to: outDir.appendingPathComponent("\(name).png"))
    }
    outcomes.append(Outcome(pose: name, ok: image != nil, note: note, secs: secs))
    print(String(format: "%-6@ %@ %.1fs  %@", name as NSString, image != nil ? "ok  " : "FAIL", secs, note))
    if note.contains("429") || note.contains("API key") { print("Stopping: fix the key or wait for the quota."); break }
}

let report = (["model: \(model)", "style: \(style)", "photo: \(photoURL.lastPathComponent)"]
    + outcomes.map { String(format: "%@\t%@\t%.1fs\t%@", $0.pose, $0.ok ? "ok" : "fail", $0.secs, $0.note) })
    .joined(separator: "\n")
try? report.write(to: outDir.appendingPathComponent("report.txt"), atomically: true, encoding: .utf8)
print("\(outcomes.filter(\.ok).count)/\(poses.count) images in \(outDir.path)")
