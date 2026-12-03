using './backend.bicep'

param environmentName = readEnvironmentVariable('AZURE_ENV_NAME')
param location = readEnvironmentVariable('AZURE_LOCATION')
param deploymentId = readEnvironmentVariable('DEPLOYMENT_ID', '')
param expectedAppName = readEnvironmentVariable('BACKEND_APP_NAME', '')
// azd Publish saves this BEFORE invoking the service deployment module.
// Required here: unlike initial provisioning, a service deploy must not use a placeholder.
var publishedImage = readEnvironmentVariable('SERVICE_BACKEND_IMAGE_NAME')
param imageName = !empty(publishedImage) ? publishedImage : fail('SERVICE_BACKEND_IMAGE_NAME must contain the published image.')
param chatDeploymentName = readEnvironmentVariable('CHAT_MODEL_DEPLOYMENT_NAME', 'chat')
param searchIndexName = readEnvironmentVariable('AZURE_SEARCH_INDEX_NAME', 'pdf-rag')
param searchQueryMode = readEnvironmentVariable('SEARCH_QUERY_MODE', 'hybrid')
param semanticRankerEnabled = bool(readEnvironmentVariable('SEMANTIC_RANKER_ENABLED', 'true'))
param semanticConfiguration = readEnvironmentVariable('SEARCH_SEMANTIC_CONFIGURATION', 'default-semantic')
param semanticScoreThreshold = readEnvironmentVariable('SEMANTIC_SCORE_THRESHOLD', '2.0')
param maxRetrievedDocuments = int(readEnvironmentVariable('MAX_RETRIEVED_DOCUMENTS', '3'))
param maxPagesPerDocument = int(readEnvironmentVariable('MAX_PAGES_PER_DOCUMENT', '5'))
param pdfPreviewEnabled = bool(readEnvironmentVariable('PDF_PREVIEW_ENABLED', 'false'))
param diagnosticsEnabled = bool(readEnvironmentVariable('DIAGNOSTICS_ENABLED', 'false'))
param diagnosticsBasicAuthSecret = readEnvironmentVariable('DIAGNOSTICS_BASIC_AUTH_SECRET', '')
param containerMinReplicas = int(readEnvironmentVariable('CONTAINER_MIN_REPLICAS', '0'))
param containerMaxReplicas = int(readEnvironmentVariable('CONTAINER_MAX_REPLICAS', '2'))