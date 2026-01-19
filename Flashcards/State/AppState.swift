//
//  AppState.swift
//  Flashcards
//

import Foundation

@Observable
class AppState {
    var cards: [Card] = []
    
    private let storage = CardStorage()
    
    init() {
        cards = storage.load()
    }
    
    func addCard(_ card: Card) {
        cards.append(card)
        storage.save(cards)
    }
    
    func deleteCard(_ card: Card) {
        cards.removeAll { $0.id == card.id }
        storage.save(cards)
    }
}
