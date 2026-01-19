//
//  ReviewView.swift
//  Flashcards
//

import SwiftUI

struct ReviewView: View {
    @Environment(AppState.self) private var appState

    @Binding var showReview: Bool

    @State private var currentIndex = 0
    @State private var showMeaning = false

    // Swipe gesture state
    @GestureState private var dragOffset: CGSize = .zero
    @State private var positionOffset: CGSize = .zero
    @State private var dragProgress: Double = 0

    // Pinch gesture state
    @State private var pinchScale: CGFloat = 1.0

    // Stack fan-out animation (delayed after entering review)
    @State private var showStackOffset = false

    // Completion animation states
    @State private var showCompletionCat = false
    @State private var showCompletionTitle = false
    @State private var showCompletionSubtitle = false
    @State private var showCompletionButton = false
    @State private var showCompletionReviewAgain = false
    @State private var hideReviewToolbar = false

    private let iconColor = Color(red: 123/255, green: 123/255, blue: 126/255)

    // Card colors that rotate
    private let cardColors: [Color] = [
        Color(red: 47/255, green: 86/255, blue: 237/255),   // #2F56ED
        Color(red: 221/255, green: 84/255, blue: 28/255),   // #DD541C
        Color(red: 45/255, green: 42/255, blue: 41/255)     // #2D2A29
    ]

    private var currentCard: Card? {
        guard currentIndex < appState.cards.count else { return nil }
        return appState.cards[currentIndex]
    }

    private var hasCards: Bool {
        !appState.cards.isEmpty
    }

    // Cards to show in the stack (up to 3 behind the top card)
    private var backgroundCards: [(index: Int, card: Card, colorIndex: Int)] {
        var cards: [(Int, Card, Int)] = []
        for i in 1..<4 {
            let cardIndex = currentIndex + i
            if cardIndex < appState.cards.count {
                let colorIndex = cardIndex % 3
                cards.append((i, appState.cards[cardIndex], colorIndex))
            }
        }
        return cards
    }

    // Total offset for top card (drag + position for fly-off)
    private var totalOffset: CGFloat {
        dragOffset.width + positionOffset.width
    }

    // Rotation for top card based on drag
    private var dragRotation: Double {
        Double(totalOffset / 20)
    }

    var body: some View {
        ZStack {
            // Background
            Color(red: 245/255, green: 245/255, blue: 245/255)
                .ignoresSafeArea()

            // Card area
            if hasCards {
                // Background cards in the stack
                ForEach(backgroundCards.reversed(), id: \.0) { index, card, colorIndex in
                    backgroundCardView(card, colorIndex: colorIndex, stackIndex: index)
                }

                // Main card (top of stack)
                if let card = currentCard {
                    mainCard(card)
                }
            }

            // Completion view
            if currentCard == nil && hasCards {
                completionView
            }

            // Review toolbar overlay
            VStack {
                HStack {
                    Button {
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                            exitReview()
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.body)
                            .fontWeight(.medium)
                            .foregroundStyle(iconColor)
                            .frame(width: 44, height: 44)
                            .glassEffect(.regular.interactive())
                            .clipShape(Circle())
                    }

                    Spacer()

                    Text("Review")
                        .font(.headline)
                        .foregroundStyle(Color(.darkGray))

                    Spacer()

                    Menu {
                        Button(role: .destructive) {
                            deleteCurrentCard()
                        } label: {
                            Label("Delete Card", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.body)
                            .fontWeight(.medium)
                            .foregroundStyle(iconColor)
                            .frame(width: 44, height: 44)
                            .glassEffect(.regular.interactive())
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                Spacer()
            }
            .opacity(hideReviewToolbar ? 0 : 1)
            .offset(y: hideReviewToolbar ? 10 : 0)
            .animation(.easeOut(duration: 0.2), value: hideReviewToolbar)
        }
        .onChange(of: dragOffset) { oldValue, newValue in
            // Update drag progress based on swipe distance
            let swipeThreshold: CGFloat = 150
            let newProgress = min(1, abs(totalOffset) / swipeThreshold)

            if abs(newValue.width) > abs(oldValue.width) {
                // Dragging further - update instantly
                dragProgress = newProgress
            } else {
                // Dragging back or releasing - animate
                withAnimation(.spring(.snappy(duration: 0.25))) {
                    dragProgress = newProgress
                }
            }
        }
        .onChange(of: currentIndex) { oldValue, newValue in
            // Trigger completion animations when we've swiped past the last card
            if hasCards && newValue >= appState.cards.count {
                triggerCompletionAnimations()
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                showStackOffset = true
            }
        }
    }

    // MARK: - Main Card (top of stack)

    @ViewBuilder
    private func mainCard(_ card: Card) -> some View {
        let colorIndex = currentIndex % 3

        cardColors[colorIndex]
            .aspectRatio(3/4, contentMode: .fit)
            .noiseOverlay()
            .overlay {
                VStack(spacing: 8) {
                    Text(card.word)
                        .font(.system(size: 52, weight: .semibold))
                        .foregroundStyle(.white)

                    if showMeaning, let meaning = card.meaning {
                        Text(meaning)
                            .font(.custom("Selecta-Regular", size: 28))
                            .foregroundStyle(.white)
                    }
                }
                .padding()
            }
            .clipShape(RoundedRectangle(cornerRadius: 32))
            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 4)
            .padding(.horizontal, 60)
            .offset(x: totalOffset)
            .rotationEffect(.degrees(dragRotation))
            .zIndex(10)
            .contentShape(Rectangle())
            .onTapGesture {
                showMeaning = true
            }
            .gesture(swipeGesture)
            .gesture(pinchGesture)
            .animation(.spring(.snappy(duration: 0.25)), value: dragOffset)
    }

    // MARK: - Background Card View

    @ViewBuilder
    private func backgroundCardView(_ card: Card, colorIndex: Int, stackIndex: Int) -> some View {
        // Stack positions interpolated by dragProgress
        // As dragProgress goes 0 → 1, cards move up: index 3 → 2, index 2 → 1, index 1 → 0
        let effectiveIndex = Double(stackIndex) - dragProgress

        // Y offset: each stack position is 2pt down
        let yOffset: CGFloat = showStackOffset ? CGFloat(effectiveIndex) * 2.0 : 0

        // Rotation: each stack position is 3° more rotation
        let fanRotation: Double = showStackOffset ? effectiveIndex * 3.0 : 0

        // Cards at positions 1 and 2 are fully visible
        // Card at position 3 fades in as it transitions toward position 2
        let cardOpacity: Double = {
            if effectiveIndex <= 2 {
                return 1.0
            } else {
                return max(0, 1 - (effectiveIndex - 2))
            }
        }()

        cardColors[colorIndex]
            .aspectRatio(3/4, contentMode: .fit)
            .noiseOverlay()
            .overlay {
                Text(card.word)
                    .font(.system(size: 52, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .clipShape(RoundedRectangle(cornerRadius: 32))
            .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 4)
            .padding(.horizontal, 60)
            .offset(y: max(yOffset, 0))
            .rotationEffect(.degrees(max(fanRotation, 0)))
            .opacity(cardOpacity)
            .zIndex(Double(10 - stackIndex))
    }

    // MARK: - Swipe Gesture

    private var swipeGesture: some Gesture {
        DragGesture()
            .updating($dragOffset) { value, state, _ in
                state = value.translation
            }
            .onEnded { value in
                let threshold: CGFloat = 100

                if value.translation.width >= threshold {
                    // Haptic feedback on successful swipe
                    let impact = UIImpactFeedbackGenerator(style: .light)
                    impact.impactOccurred()

                    // Swipe right - move card off screen
                    positionOffset.width = 400

                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        // Update to next card
                        currentIndex += 1
                        showMeaning = false

                        // Reset states
                        dragProgress = 0
                        positionOffset = .zero
                    }
                } else if value.translation.width <= -threshold {
                    // Haptic feedback on successful swipe
                    let impact = UIImpactFeedbackGenerator(style: .light)
                    impact.impactOccurred()

                    // Swipe left - move card off screen
                    positionOffset.width = -400

                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        // Update to next card
                        currentIndex += 1
                        showMeaning = false

                        // Reset states
                        dragProgress = 0
                        positionOffset = .zero
                    }
                }
                // If not past threshold, dragOffset resets automatically via @GestureState
            }
    }

    // MARK: - Pinch Gesture

    private var pinchGesture: some Gesture {
        MagnificationGesture()
            .onChanged { scale in
                pinchScale = scale
            }
            .onEnded { scale in
                if scale < 0.7 {
                    // Pinch in to exit review
                    let impact = UIImpactFeedbackGenerator(style: .light)
                    impact.impactOccurred()

                    withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                        exitReview()
                    }
                }

                // Reset pinch scale
                pinchScale = 1.0
            }
    }

    // MARK: - Completion View

    private var completionView: some View {
        VStack(spacing: 0) {
            Spacer()

            // Cat illustration
            Image("Confirmatio")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 236, height: 236)
                .opacity(showCompletionCat ? 0.6 : 0)
                .offset(y: showCompletionCat ? 0 : -10)
                .animation(.easeOut(duration: 0.3), value: showCompletionCat)

            Spacer()
                .frame(height: 40)

            // Title
            Text("You've learned quite\na few words!")
                .font(.custom("Selecta-Medium", size: 32))
                .foregroundStyle(Color(red: 53/255, green: 53/255, blue: 53/255))
                .multilineTextAlignment(.center)
                .lineSpacing(2)
                .tracking(-0.32)
                .opacity(showCompletionTitle ? 1 : 0)
                .offset(y: showCompletionTitle ? 0 : -10)
                .animation(.easeOut(duration: 0.3), value: showCompletionTitle)

            Spacer()
                .frame(height: 24)

            // Subtitle
            Text("\(appState.cards.count) new words\nadded to your memory")
                .font(.custom("Selecta", size: 16))
                .foregroundStyle(Color(red: 100/255, green: 100/255, blue: 100/255))
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .opacity(showCompletionSubtitle ? 1 : 0)
                .offset(y: showCompletionSubtitle ? 0 : -10)
                .animation(.easeOut(duration: 0.3), value: showCompletionSubtitle)

            Spacer()

            // Finish button
            Button {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                    exitReview()
                }
            } label: {
                Text("Finish")
                    .font(.custom("Selecta-Medium", size: 18))
                    .foregroundStyle(.white)
                    .frame(width: 316, height: 56)
                    .background(Color(red: 32/255, green: 32/255, blue: 32/255))
                    .clipShape(RoundedRectangle(cornerRadius: 37))
            }
            .opacity(showCompletionButton ? 1 : 0)
            .offset(y: showCompletionButton ? 0 : -10)
            .animation(.easeOut(duration: 0.3), value: showCompletionButton)

            Spacer()
                .frame(height: 24)

            // Review again button
            Button {
                currentIndex = 0
                showMeaning = false
                resetCompletionAnimations()
                triggerCompletionAnimations()
            } label: {
                Text("Review again")
                    .font(.custom("Selecta", size: 18))
                    .foregroundStyle(Color(red: 136/255, green: 136/255, blue: 136/255))
            }
            .opacity(showCompletionReviewAgain ? 1 : 0)
            .offset(y: showCompletionReviewAgain ? 0 : -10)
            .animation(.easeOut(duration: 0.3), value: showCompletionReviewAgain)

            Spacer()
                .frame(height: 50)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Actions

    private func deleteCurrentCard() {
        guard let card = currentCard else { return }
        appState.deleteCard(card)
        showMeaning = false
        if currentIndex >= appState.cards.count && currentIndex > 0 {
            currentIndex = appState.cards.count - 1
        }
    }

    private func exitReview() {
        showReview = false
        showStackOffset = false
        currentIndex = 0
        showMeaning = false
        positionOffset = .zero
        dragProgress = 0
        resetCompletionAnimations()
    }

    private func resetCompletionAnimations() {
        showCompletionCat = false
        showCompletionTitle = false
        showCompletionSubtitle = false
        showCompletionButton = false
        showCompletionReviewAgain = false
        hideReviewToolbar = false
    }

    private func triggerCompletionAnimations() {
        // First hide the review toolbar
        withAnimation {
            hideReviewToolbar = true
        }

        // Then stagger the completion elements after 100ms
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation { showCompletionCat = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            withAnimation { showCompletionTitle = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            withAnimation { showCompletionSubtitle = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            withAnimation { showCompletionButton = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            withAnimation { showCompletionReviewAgain = true }
        }
    }
}

#Preview {
    @Previewable @State var showReview = true

    ReviewView(showReview: $showReview)
        .environment(AppState())
}
