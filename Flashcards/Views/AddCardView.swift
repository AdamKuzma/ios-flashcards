//
//  AddCardView.swift
//  Flashcards

import SwiftUI

struct AddCardView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    
    @State private var word = ""
    @State private var meaning = ""
    @State private var showMeaningInput = false
    @State private var cardIndex: Int = 0
    @State private var isAnimating = false
    
    @FocusState private var focusedField: Field?
    
    private let iconColor = Color(red: 123/255, green: 123/255, blue: 126/255)
    
    // Card colors that rotate (same as MainView)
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
    
    enum Field: Hashable { case word, meaning }
    
    var body: some View {
        ZStack {
            Color(red: 245/255, green: 245/255, blue: 245/255)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                ZStack {
                    // Render cards: exiting (below), current (front), next (above)
                    ForEach([cardIndex - 1, cardIndex + 1, cardIndex], id: \.self) { index in
                        let position = index - cardIndex // -1 = exiting, 0 = front, 1 = next
                        let color = cardColors[abs(index) % 3]
                        
                        cardView(color: color, isFront: position == 0)
                            .zIndex(position == 0 ? 2 : (position == 1 ? 1 : 0))
                            .scaleEffect(position == 0 ? 1.0 : (position == 1 ? 0.9 : 0.8))
                            .offset(y: position == 0 ? 0 : (position == 1 ? -40 : 60))
                            .opacity(position == -1 ? 0 : 1)
                    }
                }
                .padding(.top, 140)
                
                Spacer()
            }
            
            // Header overlay
            VStack {
                HStack {
                    Button {
                        dismiss()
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
                    
                    Text("Add cards")
                        .font(.headline)
                        .foregroundStyle(Color(.darkGray))
                    
                    Spacer()
                    
                    Button {
                        saveCurrentCardIfNeeded()
                        dismiss()
                    } label: {
                        Image(systemName: "checkmark")
                            .font(.body)
                            .fontWeight(.medium)
                            .foregroundStyle(iconColor)
                            .frame(width: 44, height: 44)
                            .glassEffect(.regular.interactive())
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                
                Spacer()
            }
        }
        .navigationBarHidden(true)
        .ignoresSafeArea(.keyboard)
        .task {
            focusedField = .word
        }
    }
    
    @ViewBuilder
    private func cardView(color: Color, isFront: Bool) -> some View {
        color
            .aspectRatio(3/4, contentMode: .fit)
            .noiseOverlay()
            .overlay {
                if isFront {
                    VStack(spacing: showMeaningInput ? 16 : 0) {
                        TextField("", text: $word, prompt: Text("enter word").foregroundStyle(.white.opacity(0.5)).font(.system(size: 32, weight: .semibold)))
                            .font(.system(size: 52, weight: .semibold))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .focused($focusedField, equals: .word)
                            .submitLabel(.next)
                            .onSubmit {
                                if !word.isEmpty {
                                    transitionToMeaning()
                                }
                            }
                        
                        // Divider line
                        Rectangle()
                            .fill(Color.white.opacity(0.15))
                            .frame(width: 130, height: 2)
                            .opacity(showMeaningInput ? 1 : 0)
                        
                        TextField("", text: $meaning, prompt: Text("enter meaning").foregroundStyle(.white.opacity(0.4)).font(.system(size: 32)))
                            .font(.custom("Selecta-Regular", size: 32))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .focused($focusedField, equals: .meaning)
                            .submitLabel(.done)
                            .onSubmit { saveWithAnimation() }
                            .opacity(showMeaningInput ? 1 : 0)
                            .allowsHitTesting(showMeaningInput)
                    }
                    .padding(.horizontal, 24)
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: showMeaningInput)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 32))
            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 4)
            .padding(.horizontal, 50)
    }
    
    private func transitionToMeaning() {
        focusedField = .meaning
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            showMeaningInput = true
        }
    }
    
    private func saveWithAnimation() {
        guard !word.isEmpty && !isAnimating else { return }
        
        isAnimating = true
        
        // Save the card
        let card = Card(word: word, meaning: meaning.isEmpty ? nil : meaning)
        appState.addCard(card)
        
        // Reset content first
        word = ""
        meaning = ""
        showMeaningInput = false
        
        // Animate to next card
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            cardIndex += 1
        }
        
        // Reset animation flag and focus
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            isAnimating = false
            focusedField = .word
        }
    }
    
    private func saveCurrentCardIfNeeded() {
        guard !word.isEmpty else { return }
        let card = Card(word: word, meaning: meaning.isEmpty ? nil : meaning)
        appState.addCard(card)
    }
}

#Preview {
    NavigationStack {
        AddCardView()
            .environment(AppState())
    }
}
