//
//  CardStorage.swift
//  Flashcards
//

import Foundation

struct CardStorage {
    private let key = "flashcards_cards"
    
    func save(_ cards: [Card]) {
        if let data = try? JSONEncoder().encode(cards) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
    
    func load() -> [Card] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let cards = try? JSONDecoder().decode([Card].self, from: data)
        else { return [] }
        return cards
    }
}
