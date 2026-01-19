//
//  Card.swift
//  Flashcards
//

import Foundation

struct Card: Identifiable, Codable {
    let id: UUID
    var word: String
    var meaning: String?
    let createdAt: Date
    
    init(word: String, meaning: String? = nil) {
        self.id = UUID()
        self.word = word
        self.meaning = meaning
        self.createdAt = Date()
    }
}
