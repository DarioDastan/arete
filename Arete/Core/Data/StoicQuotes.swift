import Foundation

/// A rotating daily stoic quote for the Home screen. Local + deterministic:
/// the pick is keyed to the day of year, so everyone sees the same quote all
/// day and it changes at midnight. No network, no repeats within a cycle.
enum StoicQuotes {
    struct Quote {
        let text: String
        let author: String
    }

    static var ofTheDay: Quote {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        return all[day % all.count]
    }

    static let all: [Quote] = [
        .init(text: "You have power over your mind — not outside events. Realize this, and you will find strength.", author: "Marcus Aurelius"),
        .init(text: "We suffer more often in imagination than in reality.", author: "Seneca"),
        .init(text: "No man is free who is not master of himself.", author: "Epictetus"),
        .init(text: "The impediment to action advances action. What stands in the way becomes the way.", author: "Marcus Aurelius"),
        .init(text: "Difficulties strengthen the mind, as labor does the body.", author: "Seneca"),
        .init(text: "First say to yourself what you would be; and then do what you have to do.", author: "Epictetus"),
        .init(text: "Waste no more time arguing about what a good man should be. Be one.", author: "Marcus Aurelius"),
        .init(text: "Luck is what happens when preparation meets opportunity.", author: "Seneca"),
        .init(text: "It is not the man who has too little, but the man who craves more, that is poor.", author: "Seneca"),
        .init(text: "Man conquers the world by conquering himself.", author: "Zeno of Citium"),
        .init(text: "The more we value things outside our control, the less control we have.", author: "Epictetus"),
        .init(text: "Dwell on the beauty of life. Watch the stars, and see yourself running with them.", author: "Marcus Aurelius"),
        .init(text: "He who fears death will never do anything worthy of a man who is alive.", author: "Seneca"),
        .init(text: "Don't explain your philosophy. Embody it.", author: "Epictetus"),
        .init(text: "Very little is needed to make a happy life; it is all within yourself, in your way of thinking.", author: "Marcus Aurelius"),
        .init(text: "Begin at once to live, and count each separate day as a separate life.", author: "Seneca"),
        .init(text: "Wealth consists not in having great possessions, but in having few wants.", author: "Epictetus"),
        .init(text: "If it is not right, do not do it. If it is not true, do not say it.", author: "Marcus Aurelius"),
        .init(text: "While we wait for life, life passes.", author: "Seneca"),
        .init(text: "Only the educated are free.", author: "Epictetus"),
        .init(text: "The best revenge is to be unlike him who performed the injury.", author: "Marcus Aurelius"),
        .init(text: "As is a tale, so is life: not how long it is, but how good it is, is what matters.", author: "Seneca"),
        .init(text: "Circumstances don't make the man; they only reveal him to himself.", author: "Epictetus"),
        .init(text: "When you arise in the morning, think of what a precious privilege it is to be alive.", author: "Marcus Aurelius"),
        .init(text: "Hang on to your youthful enthusiasms — you'll be able to use them better when you're older.", author: "Seneca"),
        .init(text: "It's not what happens to you, but how you react to it that matters.", author: "Epictetus"),
        .init(text: "Confine yourself to the present.", author: "Marcus Aurelius"),
        .init(text: "Associate with people who are likely to improve you.", author: "Seneca"),
        .init(text: "Seek not the good in external things; seek it in yourselves.", author: "Epictetus"),
        .init(text: "That which is not good for the swarm, neither is it good for the bee.", author: "Marcus Aurelius"),
        .init(text: "Every night before going to sleep, we must ask ourselves: what weakness did I overcome today? What virtue did I acquire?", author: "Seneca"),
        .init(text: "Do every act of your life as though it were the very last act of your life.", author: "Marcus Aurelius"),
    ]
}
