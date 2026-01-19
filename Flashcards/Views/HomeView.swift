//
//  HomeView.swift
//  Flashcards
//

import SwiftUI

struct HomeView: View {
    @Environment(AppState.self) private var appState

    @Binding var showReview: Bool
    @Binding var showAddCard: Bool

    // Entrance animation states
    @State private var showGreeting = false
    @State private var showCard = false
    @State private var showAddButton = false
    @State private var showStatus = false
    @State private var hasAnimatedEntrance = false

    // Pinch gesture state
    @State private var pinchScale: CGFloat = 1.0

    private let iconColor = Color(red: 123/255, green: 123/255, blue: 126/255)

    // Card colors that rotate
    private let cardColors: [Color] = [
        Color(red: 47/255, green: 86/255, blue: 237/255),   // #2F56ED
        Color(red: 221/255, green: 84/255, blue: 28/255),   // #DD541C
        Color(red: 45/255, green: 42/255, blue: 41/255)     // #2D2A29
    ]

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<21: return "Good evening"
        default: return "Good night"
        }
    }

    private var currentCard: Card? {
        appState.cards.first
    }

    private var hasCards: Bool {
        !appState.cards.isEmpty
    }

    var body: some View {
        ZStack {
            // Background
            Color(red: 245/255, green: 245/255, blue: 245/255)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top: Greeting and Status
                VStack(spacing: 4) {
                    Text(greeting)
                        .font(.custom("TiemposText-Regular", size: 34))
                        .foregroundStyle(Color(.darkText))
                        .kerning(-0.8)
                        .opacity(showGreeting ? 1 : 0)

                    Text("\(appState.cards.count) cards waiting for you")
                        .font(.custom("Selecta-Regular", size: 16))
                        .foregroundStyle(Color(red: 123/255, green: 123/255, blue: 126/255))
                        .padding(.top, 5)
                        .opacity(showStatus ? 1 : 0)
                }
                .padding(.top, 40)

                Spacer()
                Spacer()
                Spacer()

                // Middle: Card Preview
                if hasCards, let card = currentCard {
                    cardPreview(card)
                } else {
                    emptyCard
                }

                Spacer()
                Spacer()
                Spacer()

                // Bottom: Add cards button
                Button {
                    showAddCard = true
                } label: {
                    Image(systemName: "plus")
                        .font(.title2)
                        .fontWeight(.medium)
                        .foregroundStyle(iconColor)
                        .frame(width: 56, height: 56)
                        .glassEffect(.regular.interactive())
                        .clipShape(Circle())
                }
                .padding(.bottom, 40)
                .opacity(showAddButton ? 1 : 0)
            }
        }
        .ignoresSafeArea(.keyboard)
        .onAppear {
            guard !hasAnimatedEntrance else { return }
            hasAnimatedEntrance = true

            // 1. Fade in greeting after 800ms
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                withAnimation(.easeOut(duration: 0.4)) {
                    showGreeting = true
                }
            }

            // 2. After 1.8s: Card scales in + Add button fades in
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                withAnimation(.spring(response: 0.7, dampingFraction: 0.9)) {
                    showCard = true
                    showAddButton = true
                }

                // 3. After 1s more: Status text fades in
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    withAnimation(.easeOut(duration: 0.3)) {
                        showStatus = true
                    }
                }
            }
        }
    }

    // MARK: - Card Preview

    @ViewBuilder
    private func cardPreview(_ card: Card) -> some View {
        cardColors[0]
            .aspectRatio(3/4, contentMode: .fit)
            .noiseOverlay()
            .overlay {
                Text(card.word)
                    .font(.system(size: 52, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .clipShape(RoundedRectangle(cornerRadius: 32))
            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 4)
            .padding(.horizontal, 60)
            .rotationEffect(.degrees(-2))
            .scaleEffect(showCard ? 0.85 : 0.5)
            .opacity(showCard ? 1 : 0)
            .contentShape(Rectangle())
            .onTapGesture {
                // Haptic feedback when entering review
                let impact = UIImpactFeedbackGenerator(style: .light)
                impact.impactOccurred()

                withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                    showReview = true
                }
            }
            .gesture(pinchGesture)
    }

    private var emptyCard: some View {
        cardColors[0]
            .aspectRatio(3/4, contentMode: .fit)
            .noiseOverlay()
            .overlay {
                Text("No cards yet")
                    .font(.title2)
                    .foregroundStyle(.white.opacity(0.7))
            }
            .clipShape(RoundedRectangle(cornerRadius: 32))
            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 4)
            .padding(.horizontal, 60)
            .rotationEffect(.degrees(-2))
            .scaleEffect(showCard ? 0.85 : 0.5)
            .opacity(showCard ? 1 : 0)
            .animation(.spring(response: 0.6, dampingFraction: 0.7), value: showCard)
    }

    // MARK: - Pinch Gesture

    private var pinchGesture: some Gesture {
        MagnificationGesture()
            .onChanged { scale in
                pinchScale = scale
            }
            .onEnded { scale in
                if scale > 1.3 {
                    // Pinch out to enter review
                    let impact = UIImpactFeedbackGenerator(style: .light)
                    impact.impactOccurred()

                    withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                        showReview = true
                    }
                }

                // Reset pinch scale
                pinchScale = 1.0
            }
    }
}

#Preview {
    @Previewable @State var showReview = false
    @Previewable @State var showAddCard = false

    HomeView(showReview: $showReview, showAddCard: $showAddCard)
        .environment(AppState())
}
