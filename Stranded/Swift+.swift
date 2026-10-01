nonisolated extension Array {
	subscript(safely i: Int) -> Element? {
		get { indices.contains(i) ? self[i] : nil }
		set {
			switch i {
			case 0..<count: if let newValue { self[i] = newValue } else { remove(at: i) }
			case count: if let newValue { append(newValue) }
			default: break
			}
		}
	}
}

nonisolated extension String {
	var indented: String {
		"\t" + replacing("\n", with: "\n\t")
	}
}
