import SwiftUI

/// The shell: a 3-step header (Connect → Pick a place → Start) over the
/// current step. Steps 2 and 3 unlock once the desktop is connected.
struct ContentView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                stepHeader
                Divider()
                Group {
                    switch state.step {
                    case .connect: StepConnectView()
                    case .pick: StepPickView()
                    case .start: StepStartView()
                    }
                }
            }
            .navigationTitle("Transporter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Disconnect") {
                        state.isConnected = false
                        state.desktopHost = ""
                        state.isSimulating = false
                        state.routeActive = false
                        state.step = .connect
                    }
                    .disabled(!state.isConnected)
                }
            }
        }
    }

    private var stepHeader: some View {
        HStack {
            ForEach(Step.allCases, id: \.self) { step in
                Button {
                    if canGo(to: step) {
                        state.step = step
                    }
                } label: {
                    VStack(spacing: 4) {
                        Text("\(step.rawValue)")
                            .font(.caption).bold()
                            .frame(width: 28, height: 28)
                            .background(step == state.step ? Color.accentColor : Color.secondary.opacity(0.25))
                            .foregroundStyle(step == state.step ? .white : .primary)
                            .clipShape(Circle())
                        Text(step.title)
                            .font(.caption2)
                            .foregroundStyle(step == state.step ? .primary : .secondary)
                    }
                }
                .disabled(!canGo(to: step))
                if step != .start {
                    Spacer()
                }
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    private func canGo(to step: Step) -> Bool {
        switch step {
        case .connect:
            return true
        case .pick, .start:
            return state.isConnected
        }
    }
}
