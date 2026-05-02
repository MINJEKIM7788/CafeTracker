import SwiftUI

// MARK: - AI Cafe Finder

struct AICafeView: View {
    @EnvironmentObject var store: CafeStore
    @State private var query = ""
    @State private var response = ""
    @State private var isLoading = false

    private let suggestions = [
        "Quiet place to work or study",
        "Good for a date",
        "Best outdoor seating",
        "Instagrammable cafe",
        "Dog friendly cafe",
        "Late night coffee",
        "Best specialty coffee",
        "Cozy and relaxed vibe"
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerCard
                suggestionsGrid
                inputSection
                if isLoading {
                    loadingView
                } else if !response.isEmpty {
                    responseCard
                }
            }
            .padding()
        }
        .background(Color.black)
        .navigationTitle("AI Picks")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Header

    private var headerCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.15))
                    .frame(width: 48, height: 48)
                Image(systemName: "sparkles")
                    .font(.title2)
                    .foregroundColor(.orange)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("AI Cafe Finder")
                    .font(.headline)
                    .foregroundColor(.white)
                Text("Tell me what you're looking for")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
        }
        .padding()
        .background(Color(white: 0.1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Suggestion chips

    private var suggestionsGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Quick picks")
                .font(.caption)
                .foregroundColor(.gray)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(suggestions, id: \.self) { s in
                    Button {
                        query = s
                        ask()
                    } label: {
                        Text(s)
                            .font(.caption)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity)
                            .background(Color(white: 0.13))
                            .foregroundColor(.white.opacity(0.85))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
        }
    }

    // MARK: - Input

    private var inputSection: some View {
        HStack(spacing: 10) {
            TextField("Ask anything...", text: $query)
                .foregroundColor(.white)
                .padding(12)
                .background(Color(white: 0.12))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .submitLabel(.go)
                .onSubmit { ask() }

            Button(action: ask) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 36))
                    .foregroundColor(query.trimmingCharacters(in: .whitespaces).isEmpty ? .gray : .orange)
            }
            .disabled(query.trimmingCharacters(in: .whitespaces).isEmpty || isLoading)
        }
    }

    // MARK: - Loading

    private var loadingView: some View {
        HStack(spacing: 12) {
            ProgressView().tint(.orange)
            Text("Finding the best cafe for you...")
                .font(.subheadline)
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(white: 0.1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Response

    private var responseCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.caption)
                    .foregroundColor(.orange)
                Text("AI Recommendation")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            Text(response)
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.9))
                .lineSpacing(5)
        }
        .padding()
        .background(Color(white: 0.1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.orange.opacity(0.25), lineWidth: 1)
        )
    }

    // MARK: - AI Call

    private func ask() {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        isLoading = true
        response = ""

        let cafeList = store.cafes.map { c in
            "- \(c.name) (\(c.neighborhood)): \(c.tags.joined(separator: ", ")). \(c.cafeDescription)"
        }.joined(separator: "\n")

        let systemPrompt = """
        You are a helpful Toronto cafe guide. Based on the user's request, recommend 1-2 specific cafes from the list below. Be brief and friendly. Mention the cafe name, neighborhood, and why it matches. Keep your answer under 80 words.

        Available cafes:
        \(cafeList)
        """

        OllamaService.chat(system: systemPrompt, user: trimmed) { result in
            DispatchQueue.main.async {
                isLoading = false
                if case .success(let text) = result { response = text }
            }
        }
    }
}

// MARK: - Ollama Service

enum OllamaService {
    static let baseURL = "http://localhost:11434"

    static func chat(system: String, user: String, completion: @escaping (Result<String, Never>) -> Void) {
        guard let url = URL(string: "\(baseURL)/api/chat") else {
            completion(.success("Could not connect to AI.")); return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60

        let body: [String: Any] = [
            "model": "llama3.2:3b",
            "stream": false,
            "messages": [
                ["role": "system", "content": system],
                ["role": "user", "content": user]
            ]
        ]

        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.success("Failed to prepare request.")); return
        }
        request.httpBody = data

        URLSession.shared.dataTask(with: request) { data, _, error in
            if let error = error {
                let msg = (error as NSError).code == NSURLErrorCannotConnectToHost
                    ? "AI is offline. Make sure Ollama is running on your Mac."
                    : "Connection error: \(error.localizedDescription)"
                completion(.success(msg))
                return
            }
            guard let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let message = json["message"] as? [String: Any],
                  let content = message["content"] as? String else {
                completion(.success("Unexpected response from AI."))
                return
            }
            completion(.success(content.trimmingCharacters(in: .whitespacesAndNewlines)))
        }.resume()
    }
}
