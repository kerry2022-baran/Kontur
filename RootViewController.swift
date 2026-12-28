import UIKit

final class RootViewController: UIViewController, UIScrollViewDelegate, UITextFieldDelegate {
    let names = ["сегодня", "дела", "привычки", "деньги", "дневник"]
    let categories = ["еда", "транспорт", "дом", "досуг", "другое"]
    let moods = ["плохо", "так себе", "нормально", "хорошо", "отлично"]
    var section = 0
    var scroll = Scroll()
    var y: CGFloat = 0
    var width: CGFloat { return view.bounds.width }

    private let heading = UILabel()
    private let bar = UIVisualEffectView(effect: UIBlurEffect(style: .dark))
    private let lens = UIView()
    private var tabs: [UILabel] = []
    private let plus = Press(frame: .zero)
    private let dim = UIButton()
    private let panel = UIVisualEffectView(effect: UIBlurEffect(style: .dark))
    private let field = UITextField()
    private var chips: [Press] = []
    private var choice = 0
    private var composing = 1
    private var keyboard: CGFloat = 260
    private var built = false

    override var preferredStatusBarStyle: UIStatusBarStyle { return .lightContent }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard !built else { return }
        built = true
        view.addSubview(backdrop(view.bounds))
        heading.font = font(38, "Bold")
        heading.textColor = .white
        heading.layer.anchorPoint = CGPoint(x: 0, y: 0.5)
        heading.frame = CGRect(x: 22, y: 34, width: width - 44, height: 48)
        buildBar()
        show(0, direction: 0)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardMoved(_:)),
                                               name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(refresh),
                                               name: UIApplication.significantTimeChangeNotification, object: nil)
    }

    // MARK: pages
    func show(_ index: Int, direction: CGFloat) {
        section = index
        let old = scroll
        scroll = makeScroll()
        view.insertSubview(scroll, at: 1)
        render()
        heading.text = names[index]
        view.insertSubview(heading, aboveSubview: scroll)
        heading.transform = .identity
        for (i, item) in scroll.subviews.enumerated() {
            item.alpha = 0
            item.transform = CGAffineTransform(translationX: direction * 60, y: 34).scaledBy(x: 0.94, y: 0.94)
            spring(0.75, delay: min(0.4, Double(i) * 0.045), { item.alpha = 1; item.transform = .identity })
        }
        UIView.animate(withDuration: 0.22, animations: {
            old.alpha = 0
            old.transform = CGAffineTransform(translationX: -direction * 70, y: 0).scaledBy(x: 0.95, y: 0.95)
        }, completion: { _ in old.removeFromSuperview() })
    }

    private func makeScroll() -> Scroll {
        let s = Scroll(frame: CGRect(x: 0, y: 20, width: width, height: view.bounds.height - 20))
        s.delegate = self
        s.alwaysBounceVertical = true
        s.showsVerticalScrollIndicator = false
        s.contentInsetAdjustmentBehavior = .never
        return s
    }

    /// Redraws the current page in place after data changes.
    @objc func refresh() {
        scroll.subviews.forEach { $0.removeFromSuperview() }
        render()
    }

    private func render() {
        y = 74
        [today, todoPage, habitPage, moneyPage, journal][section]()
        scroll.contentSize = CGSize(width: width, height: y + 110)
    }

    func scrollViewDidScroll(_ s: UIScrollView) {
        let offset = max(-40, s.contentOffset.y)
        let scale = 1 - min(0.45, max(0, offset) / 130) + max(0, -offset) / 300
        heading.transform = CGAffineTransform(translationX: 0, y: -min(20, offset)).scaledBy(x: scale, y: scale)
        heading.alpha = 1 - min(1, max(0, offset - 40) / 60)
    }

    // MARK: floating section bar with a draggable lens
    private func buildBar() {
        bar.frame = CGRect(x: 12, y: view.bounds.height - 78, width: width - 94, height: 66)
        bar.layer.cornerRadius = 33
        bar.layer.borderWidth = 0.7
        bar.layer.borderColor = gray(1, 0.2).cgColor
        bar.clipsToBounds = true
        view.addSubview(bar)
        let w = (bar.bounds.width - 10) / 5
        lens.frame = CGRect(x: 5, y: 5, width: w, height: 56)
        lens.backgroundColor = gray(1, 0.17)
        lens.layer.cornerRadius = 28
        lens.layer.borderWidth = 0.7
        lens.layer.borderColor = gray(1, 0.35).cgColor
        bar.contentView.addSubview(lens)
        for (i, mark) in ["◉", "✓", "❖", "¤", "✎"].enumerated() {
            let x = 5 + CGFloat(i) * w
            bar.contentView.addSubview(text(mark, 19, CGRect(x: x, y: 12, width: w, height: 24), align: .center))
            let name = text(names[i], 9, CGRect(x: x + 1, y: 40, width: w - 2, height: 14), color: gray(0.75), align: .center)
            bar.contentView.addSubview(name)
            tabs.append(name)
        }
        bar.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(barTouch(_:))))
        bar.addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(barTouch(_:))))

        plus.frame = CGRect(x: width - 72, y: view.bounds.height - 75, width: 60, height: 60)
        plus.backgroundColor = .white
        plus.layer.cornerRadius = 30
        let sign = text("+", 32, plus.bounds, style: "Regular", color: .black, align: .center)
        plus.addSubview(sign)
        plus.tap = { [weak self] in self?.compose() }
        view.addSubview(plus)
    }

    @objc private func barTouch(_ g: UIGestureRecognizer) {
        let w = (bar.bounds.width - 10) / 5
        let x = g.location(in: bar).x
        let index = max(0, min(4, Int((x - 5) / w)))
        if let pan = g as? UIPanGestureRecognizer, pan.state == .began || pan.state == .changed {
            let stretch = min(0.45, abs(pan.velocity(in: bar).x) / 2500)
            spring(0.2, {
                self.lens.center.x = max(5 + w / 2, min(self.bar.bounds.width - 5 - w / 2, x))
                self.lens.transform = CGAffineTransform(scaleX: 1.08 + stretch, y: 1.08 - stretch / 2)
            })
        } else {
            go(index)
        }
    }

    func go(_ index: Int) {
        let w = (bar.bounds.width - 10) / 5
        let direction: CGFloat = index > section ? 1 : -1
        lens.transform = CGAffineTransform(scaleX: 1.35, y: 0.82)
        spring(0.55, damping: 0.62, {
            self.lens.center.x = 5 + w * (CGFloat(index) + 0.5)
            self.lens.transform = .identity
        })
        if index != section { show(index, direction: direction) }
    }

    // MARK: the plus button morphs into the editor
    private func compose() {
        composing = max(1, section)
        choice = composing == 4 ? 2 : 0
        dim.frame = view.bounds
        dim.backgroundColor = gray(0, 0.65)
        dim.alpha = 0
        dim.addTarget(self, action: #selector(close), for: .touchUpInside)
        view.addSubview(dim)
        panel.frame = plus.frame
        panel.layer.cornerRadius = 30
        panel.layer.borderWidth = 0.7
        panel.layer.borderColor = gray(1, 0.3).cgColor
        panel.clipsToBounds = true
        panel.contentView.subviews.forEach { $0.removeFromSuperview() }
        view.addSubview(panel)

        let w = width - 24
        let titles = ["новое дело", "новая привычка", "новый расход", "запись в дневник"]
        panel.contentView.addSubview(text(titles[composing - 1], 20, CGRect(x: 20, y: 16, width: w - 40, height: 26), style: "Bold"))
        field.frame = CGRect(x: 20, y: 54, width: w - 40, height: 40)
        field.text = ""
        field.font = font(18)
        field.textColor = .white
        field.tintColor = .white
        field.keyboardAppearance = .dark
        field.autocapitalizationType = .none
        field.keyboardType = composing == 3 ? .decimalPad : .default
        field.returnKeyType = .done
        field.delegate = self
        let hints = ["что нужно сделать?", "что повторять каждый день?", "сумма", "как прошёл день?"]
        field.attributedPlaceholder = NSAttributedString(string: hints[composing - 1], attributes: [.foregroundColor: gray(0.55)])
        panel.contentView.addSubview(field)

        let options = composing == 1 ? ["обычное", "важное"] : composing == 3 ? categories : composing == 4 ? moods : []
        chips = []
        let chipWidth = (w - 32) / CGFloat(max(1, options.count))
        for (i, option) in options.enumerated() {
            let chip = Press(frame: CGRect(x: 16 + CGFloat(i) * chipWidth + 2, y: 102, width: chipWidth - 4, height: 34))
            chip.layer.cornerRadius = 17
            let label = text(option, 12, chip.bounds.insetBy(dx: 4, dy: 0), align: .center)
            chip.addSubview(label)
            chip.tap = { [weak self] in self?.choice = i; self?.paintChips() }
            panel.contentView.addSubview(chip)
            chips.append(chip)
        }
        paintChips()
        let save = Press(frame: CGRect(x: 16, y: 148, width: w - 32, height: 46))
        save.backgroundColor = .white
        save.layer.cornerRadius = 23
        save.addSubview(text("добавить", 16, save.bounds, style: "Bold", color: .black, align: .center))
        save.tap = { [weak self] in self?.save() }
        panel.contentView.addSubview(save)

        panel.contentView.alpha = 0
        plus.alpha = 0
        field.becomeFirstResponder()
        spring(0.6, damping: 0.78, {
            self.dim.alpha = 1
            self.panel.frame = CGRect(x: 12, y: self.view.bounds.height - self.keyboard - 222, width: w, height: 210)
            self.panel.layer.cornerRadius = 34
            self.panel.contentView.alpha = 1
        })
    }

    private func paintChips() {
        for (i, chip) in chips.enumerated() {
            spring(0.35, {
                chip.backgroundColor = gray(1, i == self.choice ? 0.9 : 0.1)
                (chip.subviews.first as? UILabel)?.textColor = i == self.choice ? .black : .white
            })
        }
    }

    @objc private func keyboardMoved(_ note: Notification) {
        guard let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
              frame.minY < view.bounds.height else { return }
        keyboard = frame.height
        if panel.superview != nil {
            spring(0.4, { self.panel.frame.origin.y = self.view.bounds.height - self.keyboard - 222 })
        }
    }

    @objc private func close() {
        field.resignFirstResponder()
        spring(0.45, damping: 0.85, {
            self.panel.frame = self.plus.frame
            self.panel.layer.cornerRadius = 30
            self.panel.contentView.alpha = 0
            self.dim.alpha = 0
        }, done: { _ in
            self.panel.removeFromSuperview()
            self.dim.removeFromSuperview()
            self.plus.alpha = 1
        })
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        save()
        return true
    }

    private func save() {
        guard panel.superview != nil else { return }
        let value = (field.text ?? "").trimmingCharacters(in: .whitespaces)
        let amount = Double(value.replacingOccurrences(of: ",", with: ".")) ?? 0
        if value.isEmpty || (composing == 3 && !(amount > 0 && amount.isFinite)) {
            let shake = CAKeyframeAnimation(keyPath: "transform.translation.x")
            shake.values = [0, -14, 12, -8, 5, 0]
            panel.layer.add(shake, forKey: "shake")
            return
        }
        switch composing {
        case 1: Store.shared.data.todos.append(Todo(title: value, important: choice == 1, done: nil))
        case 2: Store.shared.data.habits.append(Habit(title: value))
        case 3: Store.shared.data.expenses.append(Expense(amount: amount, category: choice))
        default: Store.shared.data.notes.append(Note(text: value, mood: choice))
        }
        close()
        if section == composing { refresh() } else { go(composing) }
    }
}
