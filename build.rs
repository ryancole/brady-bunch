// Embeds the icon (assets/brady-bunch.rc) into the exes.
fn main() {
    println!("cargo:rerun-if-changed=assets/brady-bunch.rc");
    println!("cargo:rerun-if-changed=assets/brady-bunch.ico");
    embed_resource::compile("assets/brady-bunch.rc", embed_resource::NONE).manifest_required().unwrap();
}
