fn main() -> Result<(), &'static str> {
    // No account required. This example never calls confirm().
    let preview = ipto_sdk::Preview::draft(serde_json::json!({
        "name": "Fictional invoices",
        "kind": "dataset",
        "modality": "tabular",
        "volume": "100",
        "volume_unit": "records"
    }))?;
    println!("{}", preview.payload());
    Ok(())
}
