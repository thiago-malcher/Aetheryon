import XCTest
import AetheryonWorld

final class ValdrenReferenceTests: XCTestCase {
    func testReferenceAssetsRemainLocalToTavernAndBridge() {
        let props = ValdrenCourtyardBuilder.build().props
        let expected = ["bank032b": 2, "pavio032b": 1, "gota032b": 1]
        for (model, count) in expected {
            let instances = props.filter { $0.modelRelativePath == "Models/Art032/\(model).usdz" }
            XCTAssertEqual(instances.count, count, model)
            for prop in instances {
                XCTAssertTrue(prop.isProvisionalPrototype)
                XCTAssertTrue((2...9).contains(prop.position.x))
                XCTAssertTrue((-5 ... -2).contains(prop.position.z))
                XCTAssertFalse(prop.swaysInWind)
            }
        }
        XCTAssertEqual(Set(props.map(\.id)).count, props.count)
    }
}
