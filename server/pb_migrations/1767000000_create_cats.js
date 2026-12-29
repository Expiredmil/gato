/// <reference path="../pb_data/types.d.ts" />

// Creates the public "cats" collection: anyone can look, signed-in users can
// post as themselves, and only the owner can delete.
migrate((app) => {
  const users = app.findCollectionByNameOrId("users");

  const cats = new Collection({
    type: "base",
    name: "cats",
    listRule: "",
    viewRule: "",
    createRule: '@request.auth.id != "" && owner = @request.auth.id',
    updateRule: null,
    deleteRule: "owner = @request.auth.id",
    fields: [
      {
        type: "relation",
        name: "owner",
        required: true,
        maxSelect: 1,
        collectionId: users.id,
        cascadeDelete: true,
      },
      {
        type: "file",
        name: "photo",
        required: true,
        maxSelect: 1,
        maxSize: 10 * 1024 * 1024,
        mimeTypes: ["image/jpeg"],
        thumbs: ["400x400"],
      },
      { type: "text", name: "message", max: 500 },
      { type: "json", name: "tags", maxSize: 1000 },
      { type: "autodate", name: "created", onCreate: true },
    ],
    indexes: ["CREATE INDEX idx_cats_created ON cats (created)"],
  });
  app.save(cats);

  // Slows down password guessing and upload spam.
  const settings = app.settings();
  settings.meta.appName = "Gato";
  settings.rateLimits.enabled = true;
  app.save(settings);
}, (app) => {
  app.delete(app.findCollectionByNameOrId("cats"));
});
