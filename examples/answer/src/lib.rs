pub fn value() -> u32 {
    42
}

#[test]
fn returns_answer() {
    if value() != 42 {
        panic!("wrong answer");
    }
}
