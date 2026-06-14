class DatabaseService {
  DatabaseService._privateConstructor();
  static final DatabaseService instance = DatabaseService._privateConstructor();

  Future<void> init() async {
    // The node backend replaces this logic. We do not need to seed locally anymore,
    // assuming the backend handles it or we seed it via a script.
    // However, since we want dishes to be present, we can seed the backend here
    // if the backend is empty. But our DishRepository just fetches them.
    // To ensure the app works immediately, we'll keep the dish seeding logic
    // but moved it to an HTTP call if needed, or we just rely on the backend.
  }
}
