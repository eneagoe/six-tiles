import Foundation

struct SolverResult: Equatable {
    /// The reachable value closest to the target (the lower one on ties).
    let closest: Int
    /// A fewest-tile exact solution, or nil when the target is unreachable.
    let solution: String?
}

/// Exhaustive search over all expressions allowed by the strict rules.
enum Solver {
    static func solve(tiles: [Int], target: Int) -> SolverResult {
        var search = Search(target: target)
        let leaves = tiles.map { Node(value: $0, tiles: 1, expr: .leaf($0)) }
        leaves.forEach { search.consider($0) }
        search.explore(leaves)
        return SolverResult(closest: search.bestValue, solution: search.bestExact.map { format($0.expr) })
    }

    indirect enum Expr {
        case leaf(Int)
        case node(Op, Expr, Expr)
    }

    struct Node {
        let value: Int
        let tiles: Int
        let expr: Expr
    }

    private struct Search {
        let target: Int
        var bestValue = 0
        var bestDiff = Int.max
        var bestExact: Node?
        var visited = Set<[Int]>()

        init(target: Int) { self.target = target }

        mutating func consider(_ node: Node) {
            let diff = abs(node.value - target)
            if diff < bestDiff || (diff == bestDiff && node.value < bestValue) {
                bestDiff = diff
                bestValue = node.value
            }
            if diff == 0, bestExact.map({ node.tiles < $0.tiles }) ?? true {
                bestExact = node
            }
        }

        mutating func explore(_ nodes: [Node]) {
            guard nodes.count >= 2 else { return }
            let key = nodes.map { $0.value &* 8 &+ $0.tiles }.sorted()
            guard visited.insert(key).inserted else { return }
            for i in 0..<(nodes.count - 1) {
                for j in (i + 1)..<nodes.count {
                    let a = nodes[i], b = nodes[j]
                    // Once an exact solution exists, only strictly smaller ones are of interest.
                    if let limit = bestExact?.tiles, a.tiles + b.tiles >= limit { continue }
                    var rest = nodes
                    rest.remove(at: j)
                    rest.remove(at: i)
                    for combined in Solver.combinations(a, b) {
                        consider(combined)
                        rest.append(combined)
                        explore(rest)
                        rest.removeLast()
                    }
                }
            }
        }
    }

    /// Results of combining two values under the strict rules, skipping moves that cannot
    /// produce anything new (× 1, ÷ 1, and subtractions giving zero).
    private static func combinations(_ a: Node, _ b: Node) -> [Node] {
        let (hi, lo) = a.value >= b.value ? (a, b) : (b, a)
        let tiles = hi.tiles + lo.tiles
        var out: [Node] = [Node(value: hi.value + lo.value, tiles: tiles, expr: .node(.add, hi.expr, lo.expr))]
        if lo.value != 1 {
            out.append(Node(value: hi.value * lo.value, tiles: tiles, expr: .node(.multiply, hi.expr, lo.expr)))
        }
        if hi.value != lo.value {
            out.append(Node(value: hi.value - lo.value, tiles: tiles, expr: .node(.subtract, hi.expr, lo.expr)))
        }
        if lo.value > 1, hi.value % lo.value == 0 {
            out.append(Node(value: hi.value / lo.value, tiles: tiles, expr: .node(.divide, hi.expr, lo.expr)))
        }
        return out
    }

    /// Formats with the app's expression style, adding only the parentheses precedence requires.
    static func format(_ expr: Expr) -> String {
        render(expr, parentPrecedence: 0, isRightOfNonCommutative: false)
    }

    private static func render(_ expr: Expr, parentPrecedence: Int, isRightOfNonCommutative: Bool) -> String {
        switch expr {
        case .leaf(let value):
            return String(value)
        case let .node(op, left, right):
            let nonCommutative = op == .subtract || op == .divide
            let body = render(left, parentPrecedence: op.precedence, isRightOfNonCommutative: false)
                + " \(op.symbol) "
                + render(right, parentPrecedence: op.precedence, isRightOfNonCommutative: nonCommutative)
            let needsParens = op.precedence < parentPrecedence
                || (op.precedence == parentPrecedence && isRightOfNonCommutative)
            return needsParens ? "(\(body))" : body
        }
    }
}
