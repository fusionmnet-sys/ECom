// Premium draft. Everything the shop owner sets lives here. Nothing in this file is secret.
window.SHOP = {
  draft: true, // Shows the draft notice. Set to false only when a sample has passed every test in launch/SUPPLIERS.md.
  offers: [
    { id: "one", name: "One set", detail: "6 cubes, for one suitcase", price: 89, was: null, checkoutUrl: "" },
    { id: "two", name: "Two sets", detail: "12 cubes, for two travelers", price: 159, was: 178, checkoutUrl: "" }
  ],
  supportEmail: ""
};
document.querySelectorAll(".draft").forEach(e => e.hidden = !window.SHOP.draft);
