//
//  DatabaseService.swift
//  MyVoice
//
//  Created by Tobiasz Dobrowolski on 10/02/2021.
//

import UIKit
import CoreData

class DatabaseService {
    private let persistanceContainer = NSPersistentContainer(name: "Model")
    
    init() { initializeStack() }
    
    func initializeStack() {
        // Descriptions are empty when Core Data can't create its directory (e.g. the disk is full).
        // Loading stores would then raise an Objective-C exception, which Swift can't catch.
        if !persistanceContainer.persistentStoreDescriptions.isEmpty, loadStores() { return }
        
        // Keeps SQLite in memory. NSInMemoryStoreType would crash on NSBatchDeleteRequest.
        let temporaryStore = NSPersistentStoreDescription(url: URL(fileURLWithPath: "/dev/null"))
        persistanceContainer.persistentStoreDescriptions = [temporaryStore]
        loadStores()
    }
    
    @discardableResult
    private func loadStores() -> Bool {
        var isLoaded = true
        persistanceContainer.loadPersistentStores { _, error in
            if let error {
                isLoaded = false
                print(error.localizedDescription)
            }
        }
        
        return isLoaded
    }
    
    var context: NSManagedObjectContext { persistanceContainer.viewContext }
    
    // MARK: CoreData methods
    
    func delete(object: NSManagedObject) {
        context.delete(object)
        do {
            try context.save()
        } catch {
            print(error.localizedDescription)
        }
    }
}
