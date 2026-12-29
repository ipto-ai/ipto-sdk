#[tokio::main]
async fn main() -> Result<(), &'static str> {
    // First run ipto-network login in a terminal on this computer.
    let rows = ipto_sdk::requests().await?;
    for entry in rows.as_array().ok_or("expected an array")? {
        println!("{} {} {}", entry["ref"], entry["fit"], entry["title"]);
    }
    Ok(())
}
