// Duskfold draft. Everything the shop owner sets lives here. Nothing in this file is secret.
window.SHOP = {
  draft: true, // Shows the draft notice. Set to false only when a sample has passed every test in launch/DUSKFOLD.md.
  offers: [
    { id: "one", name: "One bonnet", detail: "In its own silk pouch", price: 72, was: null, checkoutUrl: "" },
    { id: "two", name: "Two bonnets", detail: "One to wear, one in the wash", price: 128, was: 144, checkoutUrl: "" }
  ],
  supportEmail: ""
};
document.querySelectorAll(".draft").forEach(e => e.hidden = !window.SHOP.draft);
