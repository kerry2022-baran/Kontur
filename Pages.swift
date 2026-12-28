import UIKit

extension RootViewController {
    private var store: Store { return Store.shared }

    private func money(_ value: Double) -> String {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.numberStyle = .decimal
        f.maximumFractionDigits = 2
        return (f.string(from: NSNumber(value: value)) ?? "0") + " " + (Locale.current.currencySymbol ?? "₽")
    }
    private func dateText(_ date: Date, _ format: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = format
        return f.string(from: date)
    }
    @discardableResult
    private func card(_ height: CGFloat, bright: CGFloat = 0.14) -> Card {
        let c = Card(CGRect(x: 16, y: y, width: width - 32, height: height), bright: bright)
        scroll.addSubview(c)
        y += height + 12
        return c
    }
    private func caption(_ string: String) {
        scroll.addSubview(text(string, 14, CGRect(x: 24, y: y + 6, width: width - 48, height: 20), color: gray(0.62)))
        y += 34
    }
    private func empty(_ string: String) {
        let c = card(96, bright: 0.08)
        c.addSubview(text(string, 15, c.bounds.insetBy(dx: 20, dy: 20), color: gray(0.65), align: .center))
    }
    /// A row that can be swiped away; the rows below glide up.
    private func row(_ height: CGFloat, delete: @escaping () -> Void) -> Card {
        let holder = SwipeRow(frame: CGRect(x: 16, y: y, width: width - 32, height: height))
        let c = Card(holder.bounds, radius: 22)
        holder.addSubview(c)
        scroll.addSubview(holder)
        y += height + 10
        holder.delete = { [weak self, weak holder] in
            guard let self = self, let holder = holder else { return }
            spring(0.45, damping: 0.85, {
                for v in self.scroll.subviews where v.frame.minY > holder.frame.minY { v.center.y -= height + 10 }
            }, done: { _ in delete(); self.refresh() })
        }
        return c
    }
    private func bars(_ values: [CGFloat], labels: [String], in c: UIView) {
        let top = max(1, values.max() ?? 1)
        let step = (c.bounds.width - 24) / CGFloat(values.count)
        for (i, value) in values.enumerated() {
            let h = max(6, 80 * value / top)
            let x = 12 + CGFloat(i) * step + step / 2 - 12
            let bar = UIView(frame: CGRect(x: x, y: c.bounds.height - 30 - h, width: 24, height: h))
            bar.backgroundColor = gray(1, value == 0 ? 0.12 : i == values.count - 1 ? 1 : 0.45)
            bar.layer.cornerRadius = min(12, h / 2)
            c.addSubview(bar)
            c.addSubview(text(labels[i], 11, CGRect(x: x - 4, y: c.bounds.height - 24, width: 32, height: 16), color: gray(0.6), align: .center))
            bar.transform = CGAffineTransform(translationX: 0, y: h / 2).scaledBy(x: 1, y: 0.01)
            spring(0.9, delay: 0.1 + Double(i) * 0.05, damping: 0.62, { bar.transform = .identity })
        }
    }

    func today() {
        caption(dateText(Date(), "EEEE, d MMMM"))
        let todos = store.visibleTodos
        let done = todos.filter { $0.done != nil }.count
        let key = Store.key(Date())
        let habits = store.data.habits
        let kept = habits.filter { $0.days.contains(key) }.count
        let note = store.data.notes.last { Calendar.current.isDateInToday($0.date) }
        let parts: [CGFloat] = [todos.isEmpty ? 0 : CGFloat(done) / CGFloat(todos.count),
                                habits.isEmpty ? 0 : CGFloat(kept) / CGFloat(habits.count),
                                note == nil ? 0 : 1]
        let hero = card(264)
        let dial = UIView(frame: CGRect(x: (hero.bounds.width - 224) / 2, y: 20, width: 224, height: 224))
        hero.addSubview(dial)
        for (i, white) in [CGFloat(1), 0.66, 0.4].enumerated() {
            ring(in: dial, radius: 104 - CGFloat(i) * 21, value: parts[i], color: gray(white))
        }
        let percent = Int((parts.reduce(0, +) / 3 * 100).rounded())
        dial.addSubview(text("\(percent)%", 32, CGRect(x: 72, y: 92, width: 80, height: 40), style: "Bold", align: .center))

        let tiles: [(String, String)] = [("дела", "\(done) из \(todos.count)"), ("привычки", "\(kept) из \(habits.count)"),
                     ("потрачено", money(store.spent(on: Date()))), ("настроение", note.map { moods[$0.mood] } ?? "нет записи")]
        let w = (width - 44) / 2
        for (i, tile) in tiles.enumerated() {
            let p = Press(frame: CGRect(x: 16 + CGFloat(i % 2) * (w + 12), y: y + CGFloat(i / 2) * 104, width: w, height: 92))
            let c = Card(p.bounds)
            c.addSubview(text(tile.0, 13, CGRect(x: 18, y: 16, width: w - 30, height: 18), color: gray(0.62)))
            c.addSubview(text(tile.1, 24, CGRect(x: 18, y: 42, width: w - 30, height: 34), style: "Bold"))
            c.isUserInteractionEnabled = false
            p.addSubview(c)
            p.tap = { [weak self] in self?.go([1, 2, 3, 4][i]) }
            scroll.addSubview(p)
        }
        y += 208
    }

    func todoPage() {
        let weekAgo = Store.day(7)
        caption("сделано за 7 дней: \(store.data.todos.filter { ($0.done ?? .distantPast) > weekAgo }.count). смахни влево, чтобы удалить")
        let todos = store.visibleTodos
        if todos.isEmpty { empty("дел пока нет. нажми +") }
        for todo in todos {
            let c = row(68) { Store.shared.data.todos.removeAll { $0.id == todo.id } }
            let check = Press(frame: CGRect(x: 8, y: 8, width: 52, height: 52))
            let dot = UIView(frame: CGRect(x: 11, y: 11, width: 30, height: 30))
            dot.isUserInteractionEnabled = false
            dot.layer.cornerRadius = 15
            dot.layer.borderWidth = 1.5
            dot.layer.borderColor = gray(1, 0.6).cgColor
            dot.backgroundColor = todo.done == nil ? .clear : .white
            dot.addSubview(text(todo.done == nil ? "" : "✓", 17, dot.bounds, style: "Bold", color: .black, align: .center))
            check.addSubview(dot)
            check.tap = { [weak self] in
                guard let i = Store.shared.data.todos.firstIndex(where: { $0.id == todo.id }) else { return }
                Store.shared.data.todos[i].done = todo.done == nil ? Date() : nil
                dot.backgroundColor = .white
                spring(0.5, damping: 0.35, { dot.transform = CGAffineTransform(scaleX: 1.5, y: 1.5) })
                spring(0.5, delay: 0.2, { dot.transform = .identity }, done: { _ in
                    if self?.section == 1 { self?.refresh() }
                })
            }
            c.addSubview(check)
            let title = text(todo.title, 17, CGRect(x: 68, y: todo.important ? 13 : 22, width: c.bounds.width - 84, height: 24),
                             color: todo.done == nil ? .white : gray(0.45))
            c.addSubview(title)
            if todo.important { c.addSubview(text("важное", 11, CGRect(x: 68, y: 40, width: 100, height: 16), color: gray(0.6))) }
        }
    }

    func habitPage() {
        caption("удерживай карточку, чтобы отметить сегодня")
        if store.data.habits.isEmpty { empty("привычек пока нет. нажми +") }
        for habit in store.data.habits {
            let c = row(124) { Store.shared.data.habits.removeAll { $0.id == habit.id } }
            let marked = habit.days.contains(Store.key(Date()))
            let hold = Press(frame: c.bounds)
            let fill = UIView(frame: CGRect(x: 0, y: 0, width: 0, height: c.bounds.height))
            fill.backgroundColor = gray(1, 0.2)
            fill.layer.cornerRadius = 22
            fill.isUserInteractionEnabled = false
            hold.addSubview(fill)
            var work: DispatchWorkItem?
            let full = c.bounds.width
            hold.on(.touchDown) { [weak self, weak fill] in
                let item = DispatchWorkItem {
                    guard let i = Store.shared.data.habits.firstIndex(where: { $0.id == habit.id }) else { return }
                    let key = Store.key(Date())
                    if marked { Store.shared.data.habits[i].days.removeAll { $0 == key } }
                    else { Store.shared.data.habits[i].days.append(key) }
                    self?.refresh()
                }
                work = item
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7, execute: item)
                UIView.animate(withDuration: 0.7) { fill?.frame.size.width = full }
            }
            hold.on([.touchUpInside, .touchUpOutside, .touchCancel]) { [weak fill] in
                work?.cancel()
                spring(0.4, { fill?.frame.size.width = 0 })
            }
            c.addSubview(hold)
            c.addSubview(text(habit.title, 18, CGRect(x: 20, y: 16, width: c.bounds.width - 140, height: 26), style: "Bold"))
            c.addSubview(text("серия: \(Store.streak(habit))", 13, CGRect(x: c.bounds.width - 120, y: 20, width: 100, height: 20), color: gray(0.7), align: .right))
            let step = (c.bounds.width - 32) / 7
            for i in 0..<7 {
                let date = Store.day(6 - i)
                let on = habit.days.contains(Store.key(date))
                let dot = text(dateText(date, "EE"), 11, CGRect(x: 16 + CGFloat(i) * step + step / 2 - 17, y: 64, width: 34, height: 34),
                               color: on ? .black : gray(0.7), align: .center)
                dot.layer.backgroundColor = gray(1, on ? 1 : 0.08).cgColor
                dot.layer.cornerRadius = 17
                c.addSubview(dot)
            }
            for v in c.subviews where v !== hold { v.isUserInteractionEnabled = false }
        }
    }

    func moneyPage() {
        let all = store.data.expenses
        let month = all.filter { Calendar.current.isDate($0.date, equalTo: Date(), toGranularity: .month) }
        caption("расходы за этот месяц")
        let chart = card(190)
        chart.addSubview(text(money(month.reduce(0) { $0 + $1.amount }), 34, CGRect(x: 20, y: 16, width: chart.bounds.width - 40, height: 44), style: "Bold"))
        bars((0..<7).map { CGFloat(store.spent(on: Store.day(6 - $0))) },
             labels: (0..<7).map { dateText(Store.day(6 - $0), "EE") }, in: chart)
        let total = max(0.01, month.reduce(0) { $0 + $1.amount })
        for (i, name) in categories.enumerated() {
            let sum = month.filter { $0.category == i }.reduce(0) { $0 + $1.amount }
            guard sum > 0 else { continue }
            let c = card(56, bright: 0.09)
            let fill = UIView(frame: CGRect(x: 0, y: 0, width: 0, height: 56))
            fill.backgroundColor = gray(1, 0.14)
            fill.layer.cornerRadius = 22
            c.addSubview(fill)
            spring(1, delay: 0.2, { fill.frame.size.width = c.bounds.width * CGFloat(sum / total) })
            c.addSubview(text(name, 15, CGRect(x: 18, y: 17, width: 130, height: 22)))
            c.addSubview(text(money(sum), 15, CGRect(x: c.bounds.width - 178, y: 17, width: 160, height: 22), align: .right))
        }
        caption("последние траты")
        if all.isEmpty { empty("трат пока нет. нажми +") }
        for e in all.reversed().prefix(30) {
            let c = row(60) { Store.shared.data.expenses.removeAll { $0.id == e.id } }
            c.addSubview(text(categories[e.category], 16, CGRect(x: 18, y: 9, width: 160, height: 22)))
            c.addSubview(text(dateText(e.date, "d MMMM, HH:mm"), 11, CGRect(x: 18, y: 33, width: 160, height: 16), color: gray(0.6)))
            c.addSubview(text(money(e.amount), 17, CGRect(x: c.bounds.width - 168, y: 19, width: 150, height: 24), style: "Bold", align: .right))
        }
    }

    func journal() {
        let notes = store.data.notes
        caption("настроение за 35 дней: чем светлее, тем лучше")
        let map = card(236)
        let step = (map.bounds.width - 32) / 7
        for i in 0..<35 {
            let key = Store.key(Store.day(34 - i))
            let mood = notes.last { Store.key($0.date) == key }?.mood
            let dot = UIView(frame: CGRect(x: 16 + CGFloat(i % 7) * step + step / 2 - 15, y: 18 + CGFloat(i / 7) * 42, width: 30, height: 30))
            dot.layer.cornerRadius = 15
            dot.backgroundColor = gray(1, mood.map { 0.22 + CGFloat($0) * 0.195 } ?? 0.05)
            map.addSubview(dot)
            dot.transform = CGAffineTransform(scaleX: 0.01, y: 0.01)
            spring(0.6, delay: Double(i) * 0.014, damping: 0.55, { dot.transform = .identity })
        }
        if notes.isEmpty { empty("записей пока нет. нажми +") }
        for note in notes.reversed().prefix(30) {
            let body = text(note.text, 16, CGRect(x: 18, y: 38, width: width - 68, height: 0), style: "Regular")
            body.numberOfLines = 0
            body.adjustsFontSizeToFitWidth = false
            body.frame.size.height = body.sizeThatFits(CGSize(width: width - 68, height: .greatestFiniteMagnitude)).height
            let c = row(body.frame.height + 54) { Store.shared.data.notes.removeAll { $0.id == note.id } }
            c.addSubview(text(dateText(note.date, "d MMMM") + ", " + moods[note.mood], 12, CGRect(x: 18, y: 14, width: width - 68, height: 18), color: gray(0.6)))
            c.addSubview(body)
        }
    }
}

private final class ActionTarget: NSObject {
    let run: () -> Void
    init(_ run: @escaping () -> Void) { self.run = run }
    @objc func fire() { run() }
}
private var actionKey: UInt8 = 0

extension UIControl {
    /// Closure-based targets for iOS 12.
    func on(_ events: UIControl.Event, _ run: @escaping () -> Void) {
        let target = ActionTarget(run)
        var list = objc_getAssociatedObject(self, &actionKey) as? [AnyObject] ?? []
        list.append(target)
        objc_setAssociatedObject(self, &actionKey, list, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        addTarget(target, action: #selector(ActionTarget.fire), for: events)
    }
}
