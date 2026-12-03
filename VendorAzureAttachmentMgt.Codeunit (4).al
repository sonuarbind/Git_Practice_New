codeunit 70111 "Vendor Azure Attachment Mgt"
{
    // Finds the blobs of a vendor in Azure (names start with "<Attachment ID>-") and links them
    // to the vendor through "Attachments Entries". The files stay in Azure; nothing is downloaded.

    // Manual action on the Vendor Card: links the files and tells the user the result.
    procedure GetAttachmentsFromAzure(var Vendor: Record Vendor)
    var
        Linked: Integer;
    begin
        Linked := LinkAttachments(Vendor);
        Message(LinkedMsg, Linked, Vendor."Attachment ID");
    end;

    // Silent version used by the background task. Returns how many new files were linked.
    procedure LinkAttachments(Vendor: Record Vendor) Linked: Integer
    var
        StoremanSetup: Record "Storeman Setup";
        ABSBlobClient: Codeunit "ABS Blob Client";
        StorageServiceAuth: Codeunit "Storage Service Authorization";
        Authorization: Interface "Storage Service Authorization";
        ABSOptionalParameters: Codeunit "ABS Optional Parameters";
        ABSContainerContent: Record "ABS Container Content" temporary;
        ABSResponse: Codeunit "ABS Operation Response";
    begin
        Vendor.TestField("Attachment ID");

        StoremanSetup.GetSetup();
        StoremanSetup.TestField("Azure Storage Account");
        StoremanSetup.TestField("Azure Container Name");
        if not StoremanSetup.HasAzureKey() then
            Error(MissingKeyErr);

        Authorization := StorageServiceAuth.CreateSharedKey(StoremanSetup.GetAzureKey());
        ABSBlobClient.Initialize(StoremanSetup."Azure Storage Account", StoremanSetup."Azure Container Name", Authorization);

        // Only blobs whose name starts with "<Attachment ID>-", e.g. "26131-"
        ABSOptionalParameters.Prefix(Format(Vendor."Attachment ID", 0, 9) + '-');
        ABSResponse := ABSBlobClient.ListBlobs(ABSContainerContent, ABSOptionalParameters);
        if not ABSResponse.IsSuccessful() then
            Error(ABSResponse.GetError());

        if ABSContainerContent.FindSet() then
            repeat
                // Skip folders
                if ABSContainerContent."Resource Type" = ABSContainerContent."Resource Type"::File then
                    if LinkBlobToVendor(Vendor, ABSContainerContent.Name, StoremanSetup) then
                        Linked += 1;
            until ABSContainerContent.Next() = 0;
    end;

    // True when the Azure connection is filled in, so automatic linking can run.
    procedure IsAzureConfigured(): Boolean
    var
        StoremanSetup: Record "Storeman Setup";
    begin
        if not StoremanSetup.Get() then
            exit(false);
        exit((StoremanSetup."Azure Storage Account" <> '') and (StoremanSetup."Azure Container Name" <> '') and StoremanSetup.HasAzureKey());
    end;

    local procedure LinkBlobToVendor(Vendor: Record Vendor; BlobName: Text; StoremanSetup: Record "Storeman Setup"): Boolean
    var
        AttachmentsEntries: Record "Attachments Entries";
        FileMgt: Codeunit "File Management";
    begin
        // "File Name" is Text[50] and is part of the key: a longer name would be cut and no longer match the blob.
        if StrLen(BlobName) > MaxStrLen(AttachmentsEntries."File Name") then
            Error(FileNameTooLongErr, BlobName, MaxStrLen(AttachmentsEntries."File Name"));

        // Skip blobs already linked to this vendor
        if AttachmentsEntries.Get(Vendor."Attachment ID", Database::Vendor, "Azure Doc Type"::Vendor, Vendor."No.", BlobName) then
            exit(false);

        AttachmentsEntries.Init();
        AttachmentsEntries."Attachment ID" := Vendor."Attachment ID";
        AttachmentsEntries."Table ID" := Database::Vendor;
        AttachmentsEntries."Doc Type" := "Azure Doc Type"::Vendor;
        AttachmentsEntries."Doc No." := Vendor."No.";
        AttachmentsEntries."File Name" := CopyStr(BlobName, 1, MaxStrLen(AttachmentsEntries."File Name"));
        AttachmentsEntries.Validate("File Extension", CopyStr(FileMgt.GetExtension(BlobName), 1, MaxStrLen(AttachmentsEntries."File Extension")));
        AttachmentsEntries."User Id" := CopyStr(UserId(), 1, MaxStrLen(AttachmentsEntries."User Id"));
        AttachmentsEntries."Attach Uploaded" := true;
        AttachmentsEntries."File Uploaded From" := "Azure Doc Type"::Vendor;
        AttachmentsEntries.URL := CopyStr(BuildBlobUrl(StoremanSetup, BlobName), 1, MaxStrLen(AttachmentsEntries.URL));
        AttachmentsEntries.Insert(true); // OnInsert sets "Attached Date"
        exit(true);
    end;

    local procedure BuildBlobUrl(StoremanSetup: Record "Storeman Setup"; BlobName: Text): Text
    begin
        exit(StrSubstNo(BlobUrlTxt, StoremanSetup."Azure Storage Account", StoremanSetup."Azure Container Name", BlobName.Replace(' ', '%20')));
    end;

    var
        MissingKeyErr: Label 'The Azure access key is not set in Storeman Setup.';
        FileNameTooLongErr: Label 'The Azure file name %1 is longer than %2 characters and cannot be stored in Attachments Entries.', Comment = '%1 = File name, %2 = Max length';
        LinkedMsg: Label '%1 attachment(s) linked from Azure for Attachment ID %2.', Comment = '%1 = Count, %2 = Attachment ID';
        BlobUrlTxt: Label 'https://%1.blob.core.windows.net/%2/%3', Locked = true;
}
