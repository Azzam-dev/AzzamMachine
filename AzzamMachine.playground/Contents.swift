import Foundation

/// Errors produced by the append-only Azzam machine memory.
enum MachineError: Error {
    /// Appending would exceed the machine hard limit.
    case tooManyCells
    /// A read attempted to access an index outside current memory.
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

    /// Reads an existing cell by index.
    ///
    /// - Parameter index: Zero-based cell index.
    /// - Returns: The bit at `index`.
    /// - Throws: `MachineError.outOfBounds` if index is invalid.
    func read(_ index: Int) throws -> Bool {
        guard cells.indices.contains(index) else { throw MachineError.outOfBounds }
        return cells[index]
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
/// `addr` values in jump instructions are program instruction indices.
enum Instruction {
    /// Stop execution.
    case halt
    /// Set current machine index register (`idx`).
    case setidx(Int)
    /// Read `machine[idx]` into `flag`.
    case read
    /// Append `false`.
    case app0
    /// Append `true`.
    case app1
    /// Unconditional jump to instruction address.
    case jmp(Int)
    /// Jump to address if `flag == true`.
    case jif1(Int)
    /// Jump to address if `flag == false`.
    case jif0(Int)
    /// Set `flag = (idx < machine.count)`.
    case len
    /// Set `idx = machine.count` (append position).
    case setend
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

        case .setidx(let value):
            idx = value
            pc += 1

        case .read:
            flag = try machine.read(idx)
            pc += 1

        case .app0:
            try machine.append(false)
            pc += 1

        case .app1:
            try machine.append(true)
            pc += 1

        case .jmp(let addr):
            try validateAddress(addr)
            pc = addr

        case .jif1(let addr):
            if flag {
                try validateAddress(addr)
                pc = addr
            } else {
                pc += 1
            }

        case .jif0(let addr):
            if !flag {
                try validateAddress(addr)
                pc = addr
            } else {
                pc += 1
            }

        case .len:
            flag = idx < machine.count
            pc += 1

        case .setend:
            idx = machine.count
            pc += 1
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

// Example software for AzzamMachine:
// 0: setidx 0   -> select first cell
// 1: read       -> flag = cell[0]
// 2: jif1 5     -> if true, jump to instruction 5
// 3: setend
// 4: app0
// 5: setend
// 6: app1
// 7: halt
let program: [Instruction] = [
    .setidx(0), // read first cell
    .read,
    .jif1(0),   // if first cell is true, jump to append 1
    .setend,    // else append 0
    .app0,
    .setend,
    .app1,      // always append 1 next
    .halt
]

var vm = AzzamVM(program: program)
print("Before:", bits(vm.machine.cells))
do {
    try vm.run()
} catch {
    print("Run failed:", error)
}
print("After:", bits(vm.machine.cells))
print("Count:", vm.machine.count, "Limit:", AzzamMachine.limit)
print("pc:", vm.pc, "idx:", vm.idx, "flag:", vm.flag)
