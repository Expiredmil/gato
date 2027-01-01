/// <reference path="../pb_data/types.d.ts" />

// Renames the "cats" collection to "photos". Records and files are kept.
migrate((app) => {
  const photos = app.findCollectionByNameOrId("cats");
  photos.name = "photos";
  photos.indexes = [
    "CREATE INDEX idx_photos_created ON photos (created)",
  ];
  app.save(photos);
}, (app) => {
  const cats = app.findCollectionByNameOrId("photos");
  cats.name = "cats";
  cats.indexes = ["CREATE INDEX idx_cats_created ON cats (created)"];
  app.save(cats);
});
