//
//  DownloadedVideo+CoreDataProperties.swift
//  
//
//  Created by Narayanasamy on 05/09/25.
//
//  This file was automatically generated and should not be edited.
//

import Foundation
import CoreData


extension DownloadedVideo {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<DownloadedVideo> {
        return NSFetchRequest<DownloadedVideo>(entityName: "DownloadedVideo")
    }

    @NSManaged public var downloadDate: Date?
    @NSManaged public var downloadProgress: Float
    @NSManaged public var downloadStatus: String?
    @NSManaged public var expiryDate: Date?
    @NSManaged public var fileSize: Int64
    @NSManaged public var id: String?
    @NSManaged public var localPath: String?
    @NSManaged public var title: String?
    @NSManaged public var url: String?

}

extension DownloadedVideo : Identifiable {

}
