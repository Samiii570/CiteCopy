import Foundation

enum LabConcepts {
    static func runAll() {
        let year = 2014
        print("Swift was introduced in \(year)")

        let forced = Int("42")!
        print("forced unwrap:", forced)

        var assumedInt: Int! = 42
        let implicitInt: Int = assumedInt
        print("implicit unwrap:", implicitInt)
        assumedInt = nil

        let a = 0b1100, b = 0b1010
        print("AND:", a & b, "OR:", a | b, "XOR:", a ^ b, "shift left:", a << 1, "NOT:", ~a)

        var i = 1
        while i <= 3 { print("while", i); i += 1 }
        i = 1
        repeat { print("repeat-while", i); i += 1 } while i <= 3

        let day = 2
        switch day {
        case 1:
            print("Sunday")
        case 2:
            print("Monday")
            fallthrough
        case 7:
            print("Saturday")
        default:
            print("Invalid day")
        }

        print("mean:", arithmeticMean(1, 2, 3, 4, 5))

        let incrementByTen = makeIncrementer(amount: 10)
        print(incrementByTen(), incrementByTen(), incrementByTen())
    }

    static func arithmeticMean(_ numbers: Double...) -> Double {
        var total: Double = 0
        for number in numbers { total += number }
        return total / Double(numbers.count)
    }

    static func makeIncrementer(amount: Int) -> () -> Int {
        var total = 0
        return {
            total += amount
            return total
        }
    }
}
