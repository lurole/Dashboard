import SwiftUI

// MARK: - Onboarding
// Führt den Nutzer durch die Ersteinrichtung:
// 1. Strava verbinden
// 2. Ziel & Level auswählen
// 3. Claude API Key eingeben

struct OnboardingView: View {

    @Environment(AppViewModel.self) private var appVM
    @Environment(\.modelContext) private var context

    @State private var currentStep: Int = 0
    @State private var selectedGoal: RunningGoal = .fiveK
    @State private var selectedLevel: FitnessLevel = .beginner
    @State private var stravaClientSecret: String = ""
    @State private var claudeAPIKey: String = ""
    @State private var showSecretInfo: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Fortschrittsanzeige
                ProgressView(value: Double(currentStep + 1), total: 3)
                    .padding(.horizontal)
                    .padding(.top)

                // Schritte
                TabView(selection: $currentStep) {
                    WelcomeStepView(
                        stravaClientSecret: $stravaClientSecret,
                        onNext: { currentStep = 1 }
                    )
                    .tag(0)

                    GoalStepView(
                        selectedGoal: $selectedGoal,
                        selectedLevel: $selectedLevel,
                        onNext: { currentStep = 2 }
                    )
                    .tag(1)

                    APIKeyStepView(
                        claudeAPIKey: $claudeAPIKey,
                        isLoading: appVM.isLoading,
                        onComplete: startOnboarding
                    )
                    .tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: currentStep)
            }
            .navigationTitle("Einrichtung")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func startOnboarding() {
        Task {
            await appVM.completeOnboarding(
                clientSecret: stravaClientSecret,
                claudeAPIKey: claudeAPIKey,
                goal: selectedGoal,
                fitnessLevel: selectedLevel,
                context: context
            )
        }
    }
}

// MARK: - Schritt 1: Strava verbinden
private struct WelcomeStepView: View {
    @Binding var stravaClientSecret: String
    var onNext: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                VStack(spacing: 12) {
                    Image(systemName: "figure.run.circle.fill")
                        .font(.system(size: 80))
                        .foregroundStyle(.orange)
                    Text("RunCoach")
                        .font(.largeTitle.bold())
                    Text("Dein persönlicher KI-Laufcoach, powered by Strava & Claude AI")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.top)

                Divider()

                // Strava Client Secret
                VStack(alignment: .leading, spacing: 8) {
                    Label("Strava App Secret", systemImage: "key.fill")
                        .font(.headline)

                    Text("Du findest deinen Client Secret unter **strava.com/settings/api** → \"My API Application\".")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    SecureField("Client Secret einfügen", text: $stravaClientSecret)
                        .textFieldStyle(.roundedBorder)
                        .textContentType(.password)
                        .autocorrectionDisabled()
                }

                // Hinweis
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(.blue)
                    Text("Das Secret wird sicher im Keychain gespeichert und verlässt dein Gerät nicht.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .background(.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))

                Button(action: onNext) {
                    Text("Weiter")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(stravaClientSecret.isEmpty)
            }
            .padding()
        }
    }
}

// MARK: - Schritt 2: Ziel & Level
private struct GoalStepView: View {
    @Binding var selectedGoal: RunningGoal
    @Binding var selectedLevel: FitnessLevel
    var onNext: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Dein Trainingsziel")
                    .font(.title2.bold())
                    .padding(.top)

                // Ziel wählen
                VStack(alignment: .leading, spacing: 8) {
                    Text("Was möchtest du erreichen?").font(.headline)
                    ForEach(RunningGoal.allCases, id: \.self) { goal in
                        Button {
                            selectedGoal = goal
                        } label: {
                            HStack {
                                Text(goal.emoji)
                                Text(goal.displayName).foregroundStyle(.primary)
                                Spacer()
                                if selectedGoal == goal {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.orange)
                                }
                            }
                            .padding()
                            .background(
                                selectedGoal == goal ? Color.orange.opacity(0.15) : Color(.systemGray6),
                                in: RoundedRectangle(cornerRadius: 10)
                            )
                        }
                    }
                }

                // Fitnesslevel wählen
                VStack(alignment: .leading, spacing: 8) {
                    Text("Dein Fitnesslevel").font(.headline)
                    ForEach(FitnessLevel.allCases, id: \.self) { level in
                        Button {
                            selectedLevel = level
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text(level.displayName).foregroundStyle(.primary).font(.body.weight(.medium))
                                    Spacer()
                                    if selectedLevel == level {
                                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.orange)
                                    }
                                }
                                Text(level.description)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding()
                            .background(
                                selectedLevel == level ? Color.orange.opacity(0.15) : Color(.systemGray6),
                                in: RoundedRectangle(cornerRadius: 10)
                            )
                        }
                    }
                }

                Button(action: onNext) {
                    Text("Weiter")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .padding()
        }
    }
}

// MARK: - Schritt 3: Claude API Key
private struct APIKeyStepView: View {
    @Binding var claudeAPIKey: String
    var isLoading: Bool
    var onComplete: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(spacing: 8) {
                    Image(systemName: "brain.head.profile.fill")
                        .font(.system(size: 60))
                        .foregroundStyle(.purple)
                    Text("KI-Coach einrichten")
                        .font(.title2.bold())
                    Text("Der Coach läuft mit Claude AI von Anthropic.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.top)

                VStack(alignment: .leading, spacing: 8) {
                    Label("Claude API Key", systemImage: "key.fill")
                        .font(.headline)

                    Text("Erstelle einen API Key kostenlos unter **console.anthropic.com** → API Keys.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    SecureField("sk-ant-...", text: $claudeAPIKey)
                        .textFieldStyle(.roundedBorder)
                        .textContentType(.password)
                        .autocorrectionDisabled()
                        .autocapitalization(.none)
                }

                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "lock.shield.fill")
                        .foregroundStyle(.green)
                    Text("Der API Key wird ausschließlich auf deinem Gerät im Keychain gespeichert. Er wird niemals an Dritte weitergegeben.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .background(.green.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))

                Button(action: onComplete) {
                    if isLoading {
                        HStack {
                            ProgressView().tint(.white)
                            Text("Verbinde Strava...")
                        }
                        .frame(maxWidth: .infinity)
                    } else {
                        Text("Jetzt verbinden & loslegen")
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(claudeAPIKey.isEmpty || isLoading)
            }
            .padding()
        }
    }
}
