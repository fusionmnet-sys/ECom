// Everything the shop owner sets lives here. Nothing in this file is secret.
window.SHOP = {
  // Checkout links (must start with https://). While a link is empty its button says "Opening soon".
  offers: [
    { id: "one", name: "One set", detail: "6 cubes, for one suitcase", price: 39, was: null, checkoutUrl: "" },
    { id: "two", name: "Two sets", detail: "12 cubes, for two travelers", price: 69, was: 78, checkoutUrl: "" }
  ],
  // A business inbox, not a personal one. While empty, the contact line is hidden.
  supportEmail: ""
};
