import Playgrounds
import Foundation
import SwiftUI

#Playground {
    protocol FeedItem: Identifiable {
        var title: String { get }
        var priority: Int { get }
    }

    struct Article: FeedItem {
        let id: UUID
        let title: String
        let score: Int
        var priority: Int { score }
    }

    struct Post: FeedItem {
        let id: UUID
        let title: String
        let score: Int
        var priority: Int { score }
    }

    struct Ad: FeedItem {
        let id: Int
        let title: String
        var priority: Int { 100 }
    }

    func topItems<T: Collection>(_ items: T, limit: Int) -> [T.Element] where T.Element: FeedItem {
        Array(items.sorted { $0.priority > $1.priority }.prefix(limit))
    }

    func makePlaceholder() -> some FeedItem {
        Article(id: UUID(), title: "Placeholder", score: 0)
    }

    let feed: [any FeedItem] = [Article(id: UUID(), title: "Article", score: 1),
                                           Ad(id: 1, title: "Add")]

    //Task 3. Existentials. Create let feed: [any FeedItem] with one Article and one Ad. Predict: does topItems(feed, limit: 1) compile? Then write a version that works for the mixed feed.

    func topItems(_ items: [any FeedItem] , limit: Int) -> [any FeedItem]  {
        Array(items.sorted { $0.priority > $1.priority }.prefix(limit))
    }

    let top: [any FeedItem] = topItems(feed, limit: 1)

    //Solution
    //let feed: [any FeedItem] = [
    //    Article(id: UUID(), title: "Swift 6 tips", score: 80),
    //    Ad(id: 1, title: "Buy stuff")
    //]
    //
    //// topItems(feed, limit: 1)
    //// ❌ Type 'any FeedItem' cannot conform to 'FeedItem'.
    //// The existential is not the protocol, and implicit opening
    //// does not reach inside an array.
    //
    //func topMixedItems(_ items: [any FeedItem], limit: Int) -> [any FeedItem] {
    //    Array(items.sorted { $0.priority > $1.priority }.prefix(limit))
    //}
    //// Each .priority is a dynamic dispatch through a witness table.


    //Task 4. Predict costs before running: MemoryLayout<Article>.size, MemoryLayout<Ad>.size, MemoryLayout<any FeedItem>.size. Which value gets a heap box inside the existential? What's the static type of feed[0].id? Then verify with print.

    //Solution
    print(MemoryLayout<Article>.size)        // 40 (UUID 16 + String 16 + Int 8)
    print(MemoryLayout<Ad>.size)             // 24 (Int 8 + String 16)
    print(MemoryLayout<any FeedItem>.size)   // 40 (24 buffer + metadata + 1 witness table)
    //
    //// Article (40 B) > 24 B buffer  → heap-boxed inside 'any FeedItem'
    //// Ad (24 B) fits exactly        → stored inline
    //
    //feed[0].id   // type: any Hashable
    //// ID is an associated type with upper bound Hashable,
    //// so it's erased to 'any Hashable' through the existential.

    //Task 5. Same-type constraints. First write isSameItem(_ a: some FeedItem, _ b: some FeedItem) -> Bool { a.id == b.id }.
    //Does it compile?
    //Fix it for (a) two items of the same type

    func isSameItem<T: FeedItem>(_ a: T, _ b: T) -> Bool { a.id == b.id }

    print(isSameItem(Ad(id: 1, title: "some"), Ad(id: 1, title: "some")))
    print(isSameItem(Article(id: UUID(), title: "some", score: 1), Article(id: UUID(), title: "some", score: 1)))

    //(b) two different item types that share the same ID type.

    func isSameItem<A: FeedItem,B: FeedItem>(_ a: A, _ b: B) -> Bool where A.ID == B.ID { a.id == b.id }

    print(isSameItem(Article(id: UUID(), title: "some", score: 1), Post(id: UUID(), title: "some", score: 2)))

//    task 6. SwiftUI + opaque types. Write func badge(for item: any FeedItem) -> some View that
//    shows Image(systemName: "megaphone") for ads and Text with the priority otherwise.
//    Why does a plain if/else with two return statements fail?
    
    @ViewBuilder
    func badge(for item: any FeedItem) -> some View {
        if item is Ad {
            Image(systemName: "megaphone")
        } else {
            Text("\(item.priority)")
        }
    }

    // Without @ViewBuilder: Image vs Text = two concrete types → error.
    // @ViewBuilder produces one type: _ConditionalContent<Image, Text>.
    // A View's 'body' gets @ViewBuilder implicitly; helper funcs don't.
    
//    Task 7. Design trade-off. The feed has 10,000 items re-sorted on every refresh,
//    and you only ever have articles and ads. Replace [any FeedItem] with an enum.
//    What do you gain, and what do you give up?

//    Solution
    enum FeedEntry: Identifiable {
        case article(Article)
        case ad(Ad)

        var id: String {
            switch self {
            case .article(let a): "article-\(a.id)"
            case .ad(let d):      "ad-\(d.id)"
            }
        }
        var priority: Int {
            switch self {
            case .article(let a): a.priority
            case .ad(let d):      d.priority
            }
        }
    }

    // Gains: no heap boxes, no witness-table dispatch (a switch the
    // optimizer can see), contiguous storage roughly the size of the
    // largest payload plus a possible tag, exhaustive switching.
    // Costs: the set is closed. Adding a new item type means editing
    // the enum and every switch. A third-party module can't add cases.
    // Rule: closed and known set → enum; open/extensible → any.
}
