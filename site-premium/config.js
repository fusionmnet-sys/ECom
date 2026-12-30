// Premium draft. Everything the shop owner sets lives here. Nothing in this file is secret.
window.SHOP = {
  draft: true, // Shows the draft notice. Set to false only when a sample has passed every test in launch/SUPPLIERS.md.
  offers: [
    { id: "one", name: "One set", detail: "6 cubes, for one suitcase", price: 89, was: null, checkoutUrl: "" },
    { id: "two", name: "Two sets", detail: "12 cubes, for two travelers", price: 159, was: 178, checkoutUrl: "" }
  ],
  // Two pre-launch rounds, then normal sales. Read launch/PRELAUNCH.md before opening one.
  // Pre-orders stay closed until shipBy AND a preorderUrl are filled in. Set on: false when both rounds are done.
  prelaunch: {
    on: true,
    round: 1,
    sets: 175, // How many sets this round may sell. Set the same limit in Wix, which does the counting.
    shipBy: "", // The latest date you can truly ship by, such as "June 30, 2027".
    offers: { one: { price: 79, preorderUrl: "" }, two: { price: 139, preorderUrl: "" } }
  },
  supportEmail: ""
};
document.querySelectorAll(".draft").forEach(e => e.hidden = !window.SHOP.draft);
