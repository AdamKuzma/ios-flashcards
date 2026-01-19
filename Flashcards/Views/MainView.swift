//
//  MainView.swift
//  Flashcards
//

import SwiftUI

struct MainView: View {
    @Environment(AppState.self) private var appState
    
    @State private var showReview = false
    @State private var showAddCard = false
    @State private var currentIndex = 0
    @State private var showMeaning = false
    
    // Swipe gesture state (like reference code)
    @GestureState private var dragOffset: CGSize = .zero
    @State private var positionOffset: CGSize = .zero
    @State private var dragProgress: Double = 0
    
    // Pinch gesture state
    @State private var pinchScale: CGFloat = 1.0
    
    // Entrance animation states
    @State private var showGreeting = false
    @State private var showCard = false
    @State private var showAddButton = false
    @State private var showStatus = false
    @State private var hasAnimatedEntrance = false
    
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
        Color(red: 47/255, green: 86/255, blue: 237/255),   // #2F56ED - Blue
        Color(red: 221/255, green: 84/255, blue: 28/255),   // #DD541C - Orange
        Color(red: 45/255, green: 42/255, blue: 41/255),    // #2D2A29 - Dark Gray
        Color(red: 5/255, green: 107/255, blue: 73/255),    // #056B49 - Green
        Color(red: 31/255, green: 111/255, blue: 122/255),  // #1F6F7A - Teal
        Color(red: 92/255, green: 58/255, blue: 94/255),    // #5C3A5E - Purple
        Color(red: 111/255, green: 131/255, blue: 35/255)   // #6F8323 - Olive
    ]
    
    @State private var startingColorIndex = Int.random(in: 0..<7)
    
    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<21: return "Good evening"
        default: return "Good night"
        }
    }
    
    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: Date())
    }
    
    private var currentCard: Card? {
        guard currentIndex < appState.cards.count else { return nil }
        return appState.cards[currentIndex]
    }
    
    private var hasCards: Bool {
        !appState.cards.isEmpty
    }
    
    // Cards to show in the stack (up to 3 behind the top card)
    // Include an extra card so it can appear during swipe progression
    private var backgroundCards: [(index: Int, card: Card, colorIndex: Int)] {
        var cards: [(Int, Card, Int)] = []
        for i in 1..<4 {  // Show cards at positions 1, 2, 3 behind the top card
            let cardIndex = currentIndex + i
            if cardIndex < appState.cards.count {
                let colorIndex = (cardIndex + startingColorIndex) % cardColors.count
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
        NavigationStack {
            ZStack {
                // Background
                Color(red: 245/255, green: 245/255, blue: 245/255)
                    .ignoresSafeArea()
                
                // Home UI (fades out when review is shown)
                homeUI
                    .opacity(showReview ? 0 : 1)
                    .animation(.easeInOut(duration: 0.3), value: showReview)
                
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
                } else {
                    // Empty state
                    emptyCard
                        .opacity(showReview ? 0 : 1)
                }
                
                // Completion view
                if showReview && currentCard == nil && hasCards {
                    completionView
                }
                
                // Review UI hints (fades in when review is shown)
                if showReview && currentCard != nil {
                    VStack {
                        Spacer()
                        // Text("Tap to reveal • Swipe to continue")
                        //     .font(.caption)
                        //     .foregroundStyle(Color(.darkGray))
                        //     .padding(.bottom, 40)
                    }
                    .opacity(showReview ? 1 : 0)
                    .animation(.easeInOut(duration: 0.3), value: showReview)
                }
                // Review toolbar overlay (custom, doesn't affect layout)
                if showReview {
                    VStack {
                        HStack {
                            Button {
                                withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                                    showReview = false
                                    showStackOffset = false
                                    currentIndex = 0
                                    showMeaning = false
                                    positionOffset = .zero
                                    dragProgress = 0
                                    resetCompletionAnimations()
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
            }
            .navigationBarHidden(true)
            .navigationDestination(isPresented: $showAddCard) {
                AddCardView()
            }
            .onChange(of: dragOffset) { oldValue, newValue in
                // Update drag progress based on swipe distance (like reference code)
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
                if showReview && hasCards && newValue >= appState.cards.count {
                    triggerCompletionAnimations()
                }
            }
            .onAppear {
                guard !hasAnimatedEntrance else { return }
                hasAnimatedEntrance = true
                
                // 1. Fade in greeting after 300ms
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                    withAnimation(.easeOut(duration: 0.4)) {
                        showGreeting = true
                    }
                }
                
                // 2. After 1.4s: Card scales in + Add button fades in
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                    withAnimation(.spring(response: 0.7, dampingFraction: 0.9)) {
                        showCard = true
                        showAddButton = true
                    }
                    
                    // 3. After 800ms more: Status text fades in
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        withAnimation(.easeOut(duration: 0.3)) {
                            showStatus = true
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Home UI
    
    private var homeUI: some View {
        VStack(spacing: 0) {
            // Top: Date, Greeting, Status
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
    
    // MARK: - Main Card (single card that animates between home and review)
    
    @ViewBuilder
    private func mainCard(_ card: Card) -> some View {
        let colorIndex = (currentIndex + startingColorIndex) % cardColors.count
        
        cardColors[colorIndex]
            .aspectRatio(3/4, contentMode: .fit)
            .noiseOverlay()
            .overlay {
                VStack(spacing: 8) {
                    Text(card.word)
                        .font(.system(size: 52, weight: .semibold))
                        .foregroundStyle(.white)
                    
                    if showReview && showMeaning, let meaning = card.meaning {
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
            .offset(x: showReview ? totalOffset : 0)
            .rotationEffect(.degrees(showReview ? dragRotation : -2))
            .scaleEffect(showReview ? 1 : (showCard ? 0.85 : 0.5))
            .opacity(showReview ? 1 : (showCard ? 1 : 0))
            .zIndex(10)
            .contentShape(Rectangle())
            .onTapGesture {
                if !showReview {
                    // Haptic feedback when entering review
                    let impact = UIImpactFeedbackGenerator(style: .light)
                    impact.impactOccurred()
                    
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                        showReview = true
                        showStackOffset = true
                    }
                } else {
                    showMeaning = true
                }
            }
            .gesture(showReview ? swipeGesture : nil)
            .gesture(pinchGesture)
            .animation(.spring(.snappy(duration: 0.25)), value: dragOffset)
            // Mode transitions use explicit withAnimation, no implicit animation needed
    }
    
    // MARK: - Pinch Gesture
    
    private var pinchGesture: some Gesture {
        MagnificationGesture()
            .onChanged { scale in
                pinchScale = scale
            }
            .onEnded { scale in
                if !showReview && scale > 1.3 {
                    // Pinch out from home - enter review
                    let impact = UIImpactFeedbackGenerator(style: .light)
                    impact.impactOccurred()
                    
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                        showReview = true
                        showStackOffset = true
                    }
                } else if showReview && scale < 0.7 {
                    // Pinch in from review - go back to home
                    let impact = UIImpactFeedbackGenerator(style: .light)
                    impact.impactOccurred()
                    
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                        showReview = false
                        showStackOffset = false
                        currentIndex = 0
                        showMeaning = false
                        positionOffset = .zero
                        dragProgress = 0
                    }
                }
                
                // Reset pinch scale
                pinchScale = 1.0
            }
    }
    
    // MARK: - Background Card View (positioned in stack)
    
    @ViewBuilder
    private func backgroundCardView(_ card: Card, colorIndex: Int, stackIndex: Int) -> some View {
        // Stack positions interpolated by dragProgress (like reference code)
        // As dragProgress goes 0 → 1, cards move up: index 3 → 2, index 2 → 1, index 1 → 0
        let effectiveIndex = Double(stackIndex) - dragProgress
        
        // Y offset: each stack position is 2pt down
        let yOffset: CGFloat = showStackOffset ? CGFloat(effectiveIndex) * 2.0 : 0
        
        // Rotation: each stack position is 3° more rotation
        let fanRotation: Double = showStackOffset ? effectiveIndex * 3.0 : 0
        
        // Home state: cards share -2° rotation
        let baseRotation = showReview ? 0.0 : -2.0
        let finalRotation = baseRotation + max(fanRotation, 0)
        
        // Cards at positions 1 and 2 are fully visible
        // Card at position 3 fades in as it transitions toward position 2
        let cardOpacity: Double = {
            if effectiveIndex <= 2 {
                return 1.0  // Fully visible
            } else {
                // Fade in from 0 to 1 as effectiveIndex goes from 3 to 2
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
            .rotationEffect(.degrees(finalRotation))
            .scaleEffect(showReview ? 1 : (showCard ? 0.85 : 0.5))
            .opacity(showCard ? cardOpacity : 0)
            .zIndex(Double(10 - stackIndex))
            // No animation modifiers - background cards follow dragProgress directly
            // Mode transitions (showReview, showStackOffset, showCard) use explicit withAnimation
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
                    showReview = false
                    showStackOffset = false
                    currentIndex = 0
                    dragProgress = 0
                    positionOffset = .zero
                    resetCompletionAnimations()
                }
            } label: {
                Text("Finish")
                    .font(.custom("Selecta-Medium", size: 16))
                    .foregroundStyle(.white)
                    .frame(width: 316, height: 56)
                    .background(Color(red: 32/255, green: 32/255, blue: 32/255))
                    .clipShape(RoundedRectangle(cornerRadius: 37))
            }
            .opacity(showCompletionButton ? 1 : 0)
            .offset(y: showCompletionButton ? 0 : -10)
            .animation(.easeOut(duration: 0.3), value: showCompletionButton)
            
            Spacer()
                .frame(height: 16)
            
            // Review again button
            Button {
                currentIndex = 0
                showMeaning = false
                resetCompletionAnimations()
                triggerCompletionAnimations()
            } label: {
                Text("Review again")
                    .font(.custom("Selecta", size: 16))
                    .foregroundStyle(Color(red: 136/255, green: 136/255, blue: 136/255))
            }
            .opacity(showCompletionReviewAgain ? 1 : 0)
            .offset(y: showCompletionReviewAgain ? 0 : -10)
            .animation(.easeOut(duration: 0.3), value: showCompletionReviewAgain)
        }
        .padding(.bottom, 50)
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
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) {
            withAnimation { showCompletionTitle = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            withAnimation { showCompletionSubtitle = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.13) {
            withAnimation { showCompletionButton = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            withAnimation { showCompletionReviewAgain = true }
        }
    }
}

#Preview {
    MainView()
        .environment(AppState())
}
