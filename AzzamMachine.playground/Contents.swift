import Foundation

/// Errors produced by the append-only Azzam machine memory.
enum MachineError: Error {
    /// Appending would exceed the machine hard limit.
    case tooManyCells
    /// A read attempted to access a negative index.
    case outOfBounds
}

/// AzzamMachine memory model.
///
/// Rules:
/// - Starts with exactly one cell: `[true]`
/// - Memory is append-only (no in-place updates)
/// - Maximum of 1000 cells
struct AzzamMachine {
    /// Maximum number of cells allowed.
    static let limit = 1000
    /// Raw memory cells (`false` = 0, `true` = 1).
    private(set) var cells: [Bool] = [true]

    /// Current number of cells.
    var count: Int { cells.count }

    /// Reads a cell by index.
    ///
    /// - Parameter index: Zero-based cell index.
    /// - Returns: Existing bit at `index`, or `false` if `index >= count`.
    /// - Throws: `MachineError.outOfBounds` only for negative index.
    func read(_ index: Int) throws -> Bool {
        guard index >= 0 else { throw MachineError.outOfBounds }
        return index < cells.count ? cells[index] : false
    }

    /// Appends one new bit at the end of memory.
    ///
    /// - Parameter value: Bit to append.
    /// - Throws: `MachineError.tooManyCells` if memory is already at limit.
    mutating func append(_ value: Bool) throws {
        guard cells.count < Self.limit else { throw MachineError.tooManyCells }
        cells.append(value)
    }
}

/// AzzamMachine instruction set.
///
/// `addr` values are program instruction indices.
enum Instruction {
    /// Stop execution.
    case halt
    /// One full machine step:
    /// 1) read current cell at `idx` into `flag`
    /// 2) append one bit (`true` or `false`)
    /// 3) set new `idx`
    /// 4) optionally branch by `flag`
    ///
    /// If branch address is `nil`, execution falls through to `pc + 1`.
    case step(append: Bool, nextIndex: Int, onTrue: Int?, onFalse: Int?)
}

/// Runtime errors produced by the VM.
enum VMError: Error {
    /// Program counter or jump targeted an invalid instruction index.
    case invalidAddress(Int)
    /// Execution exceeded `maxSteps` without halting.
    case stepLimitExceeded
}

/// Virtual machine that executes software for `AzzamMachine`.
struct AzzamVM {
    /// Backing append-only machine memory.
    var machine: AzzamMachine
    /// Program to execute.
    let program: [Instruction]
    /// Safety guard against infinite loops.
    let maxSteps: Int

    /// Program counter (instruction index).
    private(set) var pc = 0
    /// Current machine cell index register.
    private(set) var idx = 0
    /// 1-bit flag register used by conditionals.
    private(set) var flag = false
    /// True after `halt`.
    private(set) var halted = false

    /// Creates a VM instance.
    ///
    /// - Parameters:
    ///   - machine: Initial machine memory.
    ///   - program: Instruction list.
    ///   - maxSteps: Maximum executed steps before abort.
    init(machine: AzzamMachine = AzzamMachine(), program: [Instruction], maxSteps: Int = 10_000) {
        self.machine = machine
        self.program = program
        self.maxSteps = maxSteps
    }

    /// Validates that an instruction address exists in `program`.
    private func validateAddress(_ addr: Int) throws {
        guard program.indices.contains(addr) else {
            throw VMError.invalidAddress(addr)
        }
    }

    /// Executes exactly one instruction at `pc`.
    mutating func step() throws {
        guard !halted else { return }
        try validateAddress(pc)

        switch program[pc] {
        case .halt:
            halted = true
            pc += 1

        case .step(let appendBit, let nextIndex, let onTrue, let onFalse):
            flag = try machine.read(idx)
            try machine.append(appendBit)
            idx = nextIndex

            if flag {
                if let addr = onTrue {
                    try validateAddress(addr)
                    pc = addr
                } else {
                    pc += 1
                }
            } else {
                if let addr = onFalse {
                    try validateAddress(addr)
                    pc = addr
                } else {
                    pc += 1
                }
            }
        }
    }

    /// Runs until `halt` or until `maxSteps` is exceeded.
    mutating func run() throws {
        var steps = 0
        while !halted {
            if steps >= maxSteps { throw VMError.stepLimitExceeded }
            try step()
            steps += 1
        }
    }
}

/// Utility: convert bit array to a printable binary string.
func bits(_ values: [Bool]) -> String {
    values.map { $0 ? "1" : "0" }.joined()
}

func byteChunks(_ bitString: String) -> String {
    stride(from: 0, to: bitString.count, by: 8).map { start in
        let s = bitString.index(bitString.startIndex, offsetBy: start)
        let e = bitString.index(s, offsetBy: min(8, bitString.count - start))
        return String(bitString[s..<e])
    }.joined(separator: " ")
}

// Program goal: append ASCII bits for "Azzam":
// A    = 01000001
// z    = 01111010
// z    = 01111010
// a    = 01100001
// m    = 01101101
//
// Total payload bits = 40, plus final halt = 41 instructions (< 50).
let program: [Instruction] = [
    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),

    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),

    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),

    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),

    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: false, nextIndex: 0, onTrue: nil, onFalse: nil),
    .step(append: true, nextIndex: 0, onTrue: nil, onFalse: nil),
    .halt
]

var vm = AzzamVM(program: program)
print("Before:", bits(vm.machine.cells))
do {
    try vm.run()
} catch {
    print("Run failed:", error)
}
let payload = Array(vm.machine.cells.dropFirst())
let payloadBits = bits(payload)
print("After (full):", bits(vm.machine.cells))
print("Payload bits:", payloadBits)
print("Payload bytes:", byteChunks(payloadBits))
print("Target bytes: 01000001 01111010 01111010 01100001 01101101")
print("Count:", vm.machine.count, "Limit:", AzzamMachine.limit)
print("pc:", vm.pc, "idx:", vm.idx, "flag:", vm.flag)
