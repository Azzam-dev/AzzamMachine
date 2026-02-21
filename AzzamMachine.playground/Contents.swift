import Foundation

enum MachineError: Error {
    case tooManyCells
    case outOfBounds
}

struct AzzamMachine {
    static let limit = 1000
    private(set) var cells: [Bool] = [true] // starts with one true cell

    var count: Int { cells.count }

    func read(_ index: Int) throws -> Bool {
        guard cells.indices.contains(index) else { throw MachineError.outOfBounds }
        return cells[index]
    }

    mutating func append(_ value: Bool) throws {
        guard cells.count < Self.limit else { throw MachineError.tooManyCells }
        cells.append(value)
    }
}

func bits(_ values: [Bool]) -> String {
    values.map { $0 ? "1" : "0" }.joined()
}

var machine = AzzamMachine()
print("Before:", bits(machine.cells))
do {
    try machine.append(false)
    try machine.append(true)
} catch {
    print("Append failed:", error)
}
print("After:", bits(machine.cells))
print("Count:", machine.count, "Limit:", AzzamMachine.limit)
