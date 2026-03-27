import Foundation
import UIKit

class AIService {
    static var apiKey: String {
        if let key = UserDefaults.standard.string(forKey: "claude_api_key"), !key.isEmpty {
            return key
        }
        if let path = Bundle.main.path(forResource: "Secrets", ofType: "plist"),
           let dict = NSDictionary(contentsOfFile: path),
           let key = dict["CLAUDE_API_KEY"] as? String {
            return key
        }
        return ""
    }

    static func setAPIKey(_ key: String) {
        UserDefaults.standard.set(key, forKey: "claude_api_key")
    }

    static var hasValidKey: Bool {
        !apiKey.isEmpty
    }

    // MARK: - Claude API Types
    struct ClaudeRequest: Encodable {
        let model: String
        let max_tokens: Int
        let messages: [Message]

        struct Message: Encodable {
            let role: String
            let content: [Content]
        }

        struct Content: Encodable {
            let type: String
            let text: String?
            let source: ImageSource?

            enum CodingKeys: String, CodingKey {
                case type, text, source
            }
        }

        struct ImageSource: Encodable {
            let type: String
            let media_type: String
            let data: String
        }
    }

    struct TextOnlyRequest: Encodable {
        let model: String
        let max_tokens: Int
        let messages: [Message]

        struct Message: Encodable {
            let role: String
            let content: String
        }
    }

    struct ClaudeResponse: Decodable {
        let content: [ContentBlock]

        struct ContentBlock: Decodable {
            let type: String
            let text: String?
        }
    }

    // MARK: - Food Analysis
    static func analyzeFood(image: UIImage, weightGrams: Double?, portionDescription: String? = nil) async throws -> AIFoodAnalysis {
        guard hasValidKey else { throw AIError.noAPIKey }
        guard let imageData = image.jpegData(compressionQuality: 0.7) else { throw AIError.invalidImage }

        let base64Image = imageData.base64EncodedString()

        var prompt = """
        You are a professional nutritionist with expertise in food composition databases (USDA, etc.).
        Analyze this food image carefully:

        1. IDENTIFY the exact food items and COUNT them precisely (e.g. "3 cashew nuts", not just "cashews")
        2. ESTIMATE the weight of what you see based on visual cues and common food sizes
        3. CALCULATE nutrition using accurate per-100g values from standard food databases
        """

        if let portion = portionDescription, !portion.isEmpty {
            prompt += "\nThe user specified portion size: \(portion)."
        }
        if let weight = weightGrams {
            prompt += "\nThe food weighs approximately \(Int(weight)) grams."
        }

        prompt += """

        IMPORTANT RULES:
        - Count individual items visible in the photo (nuts, pieces, slices, etc.)
        - Use real nutritional data per 100g, then scale to the actual amount
        - For example: cashews are ~553 kcal, ~18g protein, ~30g carbs, ~44g fat per 100g. One cashew ≈ 1.5g
        - Do NOT overestimate protein - most plant foods have moderate protein
        - If unsure about quantity, estimate conservatively
        - The servingDescription must include your count/weight estimate

        Respond ONLY with a JSON object in this exact format, no other text:
        {
            "name": "food name",
            "calories": 250,
            "protein": 15.0,
            "carbs": 30.0,
            "fat": 8.0,
            "servingDescription": "3 cashew nuts (~4.5g)"
        }
        """

        let request = ClaudeRequest(
            model: "claude-sonnet-4-20250514",
            max_tokens: 400,
            messages: [
                .init(role: "user", content: [
                    .init(type: "image", text: nil, source: .init(
                        type: "base64",
                        media_type: "image/jpeg",
                        data: base64Image
                    )),
                    .init(type: "text", text: prompt, source: nil)
                ])
            ]
        )

        let data = try await callClaude(body: try JSONEncoder().encode(request))
        let claudeResponse = try JSONDecoder().decode(ClaudeResponse.self, from: data)

        guard let text = claudeResponse.content.first?.text else { throw AIError.noResponse }

        let jsonString: String
        if let range = text.range(of: "\\{[^{}]*\\}", options: .regularExpression) {
            jsonString = String(text[range])
        } else {
            jsonString = text
        }

        guard let jsonData = jsonString.data(using: .utf8) else { throw AIError.parseError }
        return try JSONDecoder().decode(AIFoodAnalysis.self, from: jsonData)
    }

    // MARK: - AI Smart Reminder
    struct SmartReminder: Decodable {
        let shouldRemind: Bool
        let delayMinutes: Int
        let title: String
        let message: String
    }

    static func planNextReminder(
        todayMeals: [(name: String, calories: Int, protein: Double, time: String)],
        calorieTarget: Int,
        proteinTarget: Double,
        currentCalories: Int,
        currentProtein: Double,
        currentHour: Int,
        mealsPerDay: Int = 4
    ) async throws -> SmartReminder {
        guard hasValidKey else { throw AIError.noAPIKey }

        let mealsDescription = todayMeals.map { meal in
            "- \(meal.time): \(meal.name) (\(meal.calories) kcal, \(Int(meal.protein))g protein)"
        }.joined(separator: "\n")

        let mealsEaten = todayMeals.count
        let mealsRemaining = max(0, mealsPerDay - mealsEaten)
        let calPerMeal = mealsRemaining > 0 ? (calorieTarget - currentCalories) / mealsRemaining : 0

        let prompt = """
        You are a smart nutrition coach. Based on the user's eating pattern today, decide WHEN to send the next reminder.

        Current time: \(currentHour):00
        Daily target: \(calorieTarget) kcal, \(Int(proteinTarget))g protein
        Consumed so far: \(currentCalories) kcal, \(Int(currentProtein))g protein
        Remaining: \(max(0, calorieTarget - currentCalories)) kcal, \(Int(max(0, proteinTarget - currentProtein)))g protein

        Target meals per day: \(mealsPerDay)
        Meals eaten so far: \(mealsEaten)
        Meals remaining: \(mealsRemaining)
        Suggested ~\(calPerMeal) kcal per remaining meal

        Meals today:
        \(mealsDescription.isEmpty ? "No meals logged yet" : mealsDescription)

        Rules:
        - The user wants to eat \(mealsPerDay) meals per day - spread reminders to help them reach this
        - Don't use fixed intervals! Analyze the gaps between meals and adapt
        - If they ate recently (< 30 min ago), wait at least 1.5-2 hours
        - If they haven't eaten for 3+ hours, remind sooner (30-60 min)
        - Don't remind before 7:00 or after 22:00
        - If the goal is already reached, no reminder needed
        - Be encouraging and motivating in the message
        - Write the message in Hebrew
        - Mention how many meals are left and roughly how many calories per meal

        Respond ONLY with JSON, no other text:
        {
            "shouldRemind": true,
            "delayMinutes": 90,
            "title": "notification title with emoji",
            "message": "friendly reminder message in Hebrew"
        }
        """

        let request = TextOnlyRequest(
            model: "claude-sonnet-4-20250514",
            max_tokens: 200,
            messages: [.init(role: "user", content: prompt)]
        )

        let data = try await callClaude(body: try JSONEncoder().encode(request))
        let claudeResponse = try JSONDecoder().decode(ClaudeResponse.self, from: data)

        guard let text = claudeResponse.content.first?.text else { throw AIError.noResponse }

        let jsonString: String
        if let range = text.range(of: "\\{[^{}]*\\}", options: .regularExpression) {
            jsonString = String(text[range])
        } else {
            jsonString = text
        }

        guard let jsonData = jsonString.data(using: .utf8) else { throw AIError.parseError }
        return try JSONDecoder().decode(SmartReminder.self, from: jsonData)
    }

    // MARK: - Network
    private static func callClaude(body: Data) async throws -> Data {
        var urlRequest = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "content-type")
        urlRequest.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        urlRequest.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        urlRequest.httpBody = body

        let (data, response) = try await URLSession.shared.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            let errorBody = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw AIError.apiError(errorBody)
        }

        return data
    }

    enum AIError: LocalizedError {
        case noAPIKey
        case invalidImage
        case apiError(String)
        case noResponse
        case parseError

        var errorDescription: String? {
            switch self {
            case .noAPIKey: return "Please set your Claude API key in Settings"
            case .invalidImage: return "Could not process the image"
            case .apiError(let msg): return "API Error: \(msg)"
            case .noResponse: return "No response from AI"
            case .parseError: return "Could not parse AI response"
            }
        }
    }
}
