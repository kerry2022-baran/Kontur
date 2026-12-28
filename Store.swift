import Foundation

struct Todo: Codable { var id = UUID(); var title: String; var important: Bool; var done: Date? }
struct Habit: Codable { var id = UUID(); var title: String; var days: [String] = [] }
struct Expense: Codable { var id = UUID(); var amount: Double; var category: Int; var date = Date() }
struct Note: Codable { var id = UUID(); var text: String; var mood: Int; var date = Date() }
struct Library: Codable {
    var todos: [Todo] = []
    var habits: [Habit] = []
    var expenses: [Expense] = []
    var notes: [Note] = []
}

/// Only what the person enters is stored; there is no sample data.
final class Store {
    static let shared = Store()
    private let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("kontur.json")
    var data = Library() { didSet { try? JSONEncoder().encode(data).write(to: url, options: .atomic) } }

    private init() {
        if let raw = try? Data(contentsOf: url), let saved = try? JSONDecoder().decode(Library.self, from: raw) {
            data = saved
        }
    }

    static func key(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }
    static func day(_ ago: Int) -> Date {
        return Calendar.current.date(byAdding: .day, value: -ago, to: Date()) ?? Date()
    }
    static func streak(_ habit: Habit) -> Int {
        let days = Set(habit.days)
        var ago = days.contains(key(Date())) ? 0 : 1
        var count = 0
        while days.contains(key(day(ago))) { count += 1; ago += 1 }
        return count
    }
    var visibleTodos: [Todo] {
        func order(_ todo: Todo) -> Int {
            let finished = todo.done == nil ? 0 : 2
            return finished + (todo.important ? 0 : 1)
        }
        return data.todos.filter { todo in todo.done.map { Calendar.current.isDateInToday($0) } ?? true }
            .sorted { order($0) < order($1) }
    }
    func spent(on date: Date) -> Double {
        return data.expenses.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }.reduce(0) { $0 + $1.amount }
    }
}
