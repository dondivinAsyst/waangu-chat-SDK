import Foundation
import WaanguCoreKit

protocol FileUploadRepositoryProtocol {
    func getPresignedUploadURLs(for request: FileUploadRequest) async -> Result<PresignedUpload, AppError>
    
    func uploadFile(to presignedPart: PresignedURLPart, fileData: Data,partNumber:Int) async -> Result<String, AppError>
    
    func uploadFileWithRetry(for request: FileUploadRequest, fileData: Data, maxRetries: Int) async -> Result<String, AppError>

    /// The link to download a stored file with: a fresh one when the stored
    /// link is signed (it expires after 15 minutes), the stored one otherwise.
    func downloadURL(for storedURL: String) async -> String
}
