import Foundation

// MARK: - Analyse ViewModel
// Ruft die KI-Analyse einer einzelnen Laufaktivität ab.

@Observable
final class AnalysisViewModel {

    var analysisText: String = ""
    var isLoading: Bool = false
    var errorMessage: String?

    private let claudeService = ClaudeService.shared

    // MARK: - Aktivität analysieren
    func analyzeActivity(_ activity: Activity, profile: UserProfile) async {
        // Falls bereits analysiert: gecachte Antwort anzeigen
        if let cachedAnalysis = activity.aiAnalysis {
            analysisText = cachedAnalysis
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            let analysis = try await claudeService.analyzeActivity(activity, profile: profile)
            analysisText = analysis

            // Analyse in Aktivität cachen (wird in Datenbank gespeichert)
            activity.aiAnalysis = analysis
            activity.analysisDate = Date()

        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - Analyse zurücksetzen (für erneute Analyse)
    func resetAnalysis(for activity: Activity) {
        activity.aiAnalysis = nil
        activity.analysisDate = nil
        analysisText = ""
    }
}
