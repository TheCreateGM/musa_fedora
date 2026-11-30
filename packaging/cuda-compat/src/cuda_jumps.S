/* libcuda shim: cuX -> muX
 * GENERATED -- ABI-identical tail-call jumps.
 * Entry points with hand-written logic are built from
 * src/*_overrides.c instead and are absent below:
 *   cuGetExportTable -> muGetExportTable (src/cuda_overrides.c)
 *   cudaGetExportTable -> musaGetExportTable (src/cudart_overrides.c)
 */
	.text
	.globl cuArray3DCreate_v2
	.type cuArray3DCreate_v2, @function
cuArray3DCreate_v2:
	jmp muArray3DCreate_v2@PLT
	.size cuArray3DCreate_v2, .-cuArray3DCreate_v2
	.globl cuArray3DGetDescriptor_v2
	.type cuArray3DGetDescriptor_v2, @function
cuArray3DGetDescriptor_v2:
	jmp muArray3DGetDescriptor_v2@PLT
	.size cuArray3DGetDescriptor_v2, .-cuArray3DGetDescriptor_v2
	.globl cuArrayCreate_v2
	.type cuArrayCreate_v2, @function
cuArrayCreate_v2:
	jmp muArrayCreate_v2@PLT
	.size cuArrayCreate_v2, .-cuArrayCreate_v2
	.globl cuArrayDestroy
	.type cuArrayDestroy, @function
cuArrayDestroy:
	jmp muArrayDestroy@PLT
	.size cuArrayDestroy, .-cuArrayDestroy
	.globl cuArrayGetDescriptor_v2
	.type cuArrayGetDescriptor_v2, @function
cuArrayGetDescriptor_v2:
	jmp muArrayGetDescriptor_v2@PLT
	.size cuArrayGetDescriptor_v2, .-cuArrayGetDescriptor_v2
	.globl cuCtxCreate_v2
	.type cuCtxCreate_v2, @function
cuCtxCreate_v2:
	jmp muCtxCreate_v2@PLT
	.size cuCtxCreate_v2, .-cuCtxCreate_v2
	.globl cuCtxDestroy_v2
	.type cuCtxDestroy_v2, @function
cuCtxDestroy_v2:
	jmp muCtxDestroy_v2@PLT
	.size cuCtxDestroy_v2, .-cuCtxDestroy_v2
	.globl cuCtxDisablePeerAccess
	.type cuCtxDisablePeerAccess, @function
cuCtxDisablePeerAccess:
	jmp muCtxDisablePeerAccess@PLT
	.size cuCtxDisablePeerAccess, .-cuCtxDisablePeerAccess
	.globl cuCtxEnablePeerAccess
	.type cuCtxEnablePeerAccess, @function
cuCtxEnablePeerAccess:
	jmp muCtxEnablePeerAccess@PLT
	.size cuCtxEnablePeerAccess, .-cuCtxEnablePeerAccess
	.globl cuCtxGetApiVersion
	.type cuCtxGetApiVersion, @function
cuCtxGetApiVersion:
	jmp muCtxGetApiVersion@PLT
	.size cuCtxGetApiVersion, .-cuCtxGetApiVersion
	.globl cuCtxGetCacheConfig
	.type cuCtxGetCacheConfig, @function
cuCtxGetCacheConfig:
	jmp muCtxGetCacheConfig@PLT
	.size cuCtxGetCacheConfig, .-cuCtxGetCacheConfig
	.globl cuCtxGetCurrent
	.type cuCtxGetCurrent, @function
cuCtxGetCurrent:
	jmp muCtxGetCurrent@PLT
	.size cuCtxGetCurrent, .-cuCtxGetCurrent
	.globl cuCtxGetDevice
	.type cuCtxGetDevice, @function
cuCtxGetDevice:
	jmp muCtxGetDevice@PLT
	.size cuCtxGetDevice, .-cuCtxGetDevice
	.globl cuCtxGetFlags
	.type cuCtxGetFlags, @function
cuCtxGetFlags:
	jmp muCtxGetFlags@PLT
	.size cuCtxGetFlags, .-cuCtxGetFlags
	.globl cuCtxGetLimit
	.type cuCtxGetLimit, @function
cuCtxGetLimit:
	jmp muCtxGetLimit@PLT
	.size cuCtxGetLimit, .-cuCtxGetLimit
	.globl cuCtxGetSharedMemConfig
	.type cuCtxGetSharedMemConfig, @function
cuCtxGetSharedMemConfig:
	jmp muCtxGetSharedMemConfig@PLT
	.size cuCtxGetSharedMemConfig, .-cuCtxGetSharedMemConfig
	.globl cuCtxGetStreamPriorityRange
	.type cuCtxGetStreamPriorityRange, @function
cuCtxGetStreamPriorityRange:
	jmp muCtxGetStreamPriorityRange@PLT
	.size cuCtxGetStreamPriorityRange, .-cuCtxGetStreamPriorityRange
	.globl cuCtxPopCurrent_v2
	.type cuCtxPopCurrent_v2, @function
cuCtxPopCurrent_v2:
	jmp muCtxPopCurrent_v2@PLT
	.size cuCtxPopCurrent_v2, .-cuCtxPopCurrent_v2
	.globl cuCtxPushCurrent_v2
	.type cuCtxPushCurrent_v2, @function
cuCtxPushCurrent_v2:
	jmp muCtxPushCurrent_v2@PLT
	.size cuCtxPushCurrent_v2, .-cuCtxPushCurrent_v2
	.globl cuCtxResetPersistingL2Cache
	.type cuCtxResetPersistingL2Cache, @function
cuCtxResetPersistingL2Cache:
	jmp muCtxResetPersistingL2Cache@PLT
	.size cuCtxResetPersistingL2Cache, .-cuCtxResetPersistingL2Cache
	.globl cuCtxSetCacheConfig
	.type cuCtxSetCacheConfig, @function
cuCtxSetCacheConfig:
	jmp muCtxSetCacheConfig@PLT
	.size cuCtxSetCacheConfig, .-cuCtxSetCacheConfig
	.globl cuCtxSetCurrent
	.type cuCtxSetCurrent, @function
cuCtxSetCurrent:
	jmp muCtxSetCurrent@PLT
	.size cuCtxSetCurrent, .-cuCtxSetCurrent
	.globl cuCtxSetLimit
	.type cuCtxSetLimit, @function
cuCtxSetLimit:
	jmp muCtxSetLimit@PLT
	.size cuCtxSetLimit, .-cuCtxSetLimit
	.globl cuCtxSetSharedMemConfig
	.type cuCtxSetSharedMemConfig, @function
cuCtxSetSharedMemConfig:
	jmp muCtxSetSharedMemConfig@PLT
	.size cuCtxSetSharedMemConfig, .-cuCtxSetSharedMemConfig
	.globl cuCtxSynchronize
	.type cuCtxSynchronize, @function
cuCtxSynchronize:
	jmp muCtxSynchronize@PLT
	.size cuCtxSynchronize, .-cuCtxSynchronize
	.globl cuDeviceCanAccessPeer
	.type cuDeviceCanAccessPeer, @function
cuDeviceCanAccessPeer:
	jmp muDeviceCanAccessPeer@PLT
	.size cuDeviceCanAccessPeer, .-cuDeviceCanAccessPeer
	.globl cuDeviceComputeCapability
	.type cuDeviceComputeCapability, @function
cuDeviceComputeCapability:
	jmp muDeviceComputeCapability@PLT
	.size cuDeviceComputeCapability, .-cuDeviceComputeCapability
	.globl cuDeviceGet
	.type cuDeviceGet, @function
cuDeviceGet:
	jmp muDeviceGet@PLT
	.size cuDeviceGet, .-cuDeviceGet
	.globl cuDeviceGetAttribute
	.type cuDeviceGetAttribute, @function
cuDeviceGetAttribute:
	jmp muDeviceGetAttribute@PLT
	.size cuDeviceGetAttribute, .-cuDeviceGetAttribute
	.globl cuDeviceGetByPCIBusId
	.type cuDeviceGetByPCIBusId, @function
cuDeviceGetByPCIBusId:
	jmp muDeviceGetByPCIBusId@PLT
	.size cuDeviceGetByPCIBusId, .-cuDeviceGetByPCIBusId
	.globl cuDeviceGetCount
	.type cuDeviceGetCount, @function
cuDeviceGetCount:
	jmp muDeviceGetCount@PLT
	.size cuDeviceGetCount, .-cuDeviceGetCount
	.globl cuDeviceGetGraphMemAttribute
	.type cuDeviceGetGraphMemAttribute, @function
cuDeviceGetGraphMemAttribute:
	jmp muDeviceGetGraphMemAttribute@PLT
	.size cuDeviceGetGraphMemAttribute, .-cuDeviceGetGraphMemAttribute
	.globl cuDeviceGetName
	.type cuDeviceGetName, @function
cuDeviceGetName:
	jmp muDeviceGetName@PLT
	.size cuDeviceGetName, .-cuDeviceGetName
	.globl cuDeviceGetP2PAttribute
	.type cuDeviceGetP2PAttribute, @function
cuDeviceGetP2PAttribute:
	jmp muDeviceGetP2PAttribute@PLT
	.size cuDeviceGetP2PAttribute, .-cuDeviceGetP2PAttribute
	.globl cuDeviceGetPCIBusId
	.type cuDeviceGetPCIBusId, @function
cuDeviceGetPCIBusId:
	jmp muDeviceGetPCIBusId@PLT
	.size cuDeviceGetPCIBusId, .-cuDeviceGetPCIBusId
	.globl cuDeviceGetProperties
	.type cuDeviceGetProperties, @function
cuDeviceGetProperties:
	jmp muDeviceGetProperties@PLT
	.size cuDeviceGetProperties, .-cuDeviceGetProperties
	.globl cuDeviceGetUuid_v2
	.type cuDeviceGetUuid_v2, @function
cuDeviceGetUuid_v2:
	jmp muDeviceGetUuid_v2@PLT
	.size cuDeviceGetUuid_v2, .-cuDeviceGetUuid_v2
	.globl cuDeviceGraphMemTrim
	.type cuDeviceGraphMemTrim, @function
cuDeviceGraphMemTrim:
	jmp muDeviceGraphMemTrim@PLT
	.size cuDeviceGraphMemTrim, .-cuDeviceGraphMemTrim
	.globl cuDevicePrimaryCtxGetState
	.type cuDevicePrimaryCtxGetState, @function
cuDevicePrimaryCtxGetState:
	jmp muDevicePrimaryCtxGetState@PLT
	.size cuDevicePrimaryCtxGetState, .-cuDevicePrimaryCtxGetState
	.globl cuDevicePrimaryCtxRelease_v2
	.type cuDevicePrimaryCtxRelease_v2, @function
cuDevicePrimaryCtxRelease_v2:
	jmp muDevicePrimaryCtxRelease_v2@PLT
	.size cuDevicePrimaryCtxRelease_v2, .-cuDevicePrimaryCtxRelease_v2
	.globl cuDevicePrimaryCtxReset_v2
	.type cuDevicePrimaryCtxReset_v2, @function
cuDevicePrimaryCtxReset_v2:
	jmp muDevicePrimaryCtxReset_v2@PLT
	.size cuDevicePrimaryCtxReset_v2, .-cuDevicePrimaryCtxReset_v2
	.globl cuDevicePrimaryCtxRetain
	.type cuDevicePrimaryCtxRetain, @function
cuDevicePrimaryCtxRetain:
	jmp muDevicePrimaryCtxRetain@PLT
	.size cuDevicePrimaryCtxRetain, .-cuDevicePrimaryCtxRetain
	.globl cuDevicePrimaryCtxSetFlags_v2
	.type cuDevicePrimaryCtxSetFlags_v2, @function
cuDevicePrimaryCtxSetFlags_v2:
	jmp muDevicePrimaryCtxSetFlags_v2@PLT
	.size cuDevicePrimaryCtxSetFlags_v2, .-cuDevicePrimaryCtxSetFlags_v2
	.globl cuDeviceSetGraphMemAttribute
	.type cuDeviceSetGraphMemAttribute, @function
cuDeviceSetGraphMemAttribute:
	jmp muDeviceSetGraphMemAttribute@PLT
	.size cuDeviceSetGraphMemAttribute, .-cuDeviceSetGraphMemAttribute
	.globl cuDeviceTotalMem_v2
	.type cuDeviceTotalMem_v2, @function
cuDeviceTotalMem_v2:
	jmp muDeviceTotalMem_v2@PLT
	.size cuDeviceTotalMem_v2, .-cuDeviceTotalMem_v2
	.globl cuDriverGetVersion
	.type cuDriverGetVersion, @function
cuDriverGetVersion:
	jmp muDriverGetVersion@PLT
	.size cuDriverGetVersion, .-cuDriverGetVersion
	.globl cuEventCreate
	.type cuEventCreate, @function
cuEventCreate:
	jmp muEventCreate@PLT
	.size cuEventCreate, .-cuEventCreate
	.globl cuEventDestroy_v2
	.type cuEventDestroy_v2, @function
cuEventDestroy_v2:
	jmp muEventDestroy_v2@PLT
	.size cuEventDestroy_v2, .-cuEventDestroy_v2
	.globl cuEventElapsedTime
	.type cuEventElapsedTime, @function
cuEventElapsedTime:
	jmp muEventElapsedTime@PLT
	.size cuEventElapsedTime, .-cuEventElapsedTime
	.globl cuEventQuery
	.type cuEventQuery, @function
cuEventQuery:
	jmp muEventQuery@PLT
	.size cuEventQuery, .-cuEventQuery
	.globl cuEventRecord
	.type cuEventRecord, @function
cuEventRecord:
	jmp muEventRecord@PLT
	.size cuEventRecord, .-cuEventRecord
	.globl cuEventRecordWithFlags
	.type cuEventRecordWithFlags, @function
cuEventRecordWithFlags:
	jmp muEventRecordWithFlags@PLT
	.size cuEventRecordWithFlags, .-cuEventRecordWithFlags
	.globl cuEventRecordWithFlags_ptsz
	.type cuEventRecordWithFlags_ptsz, @function
cuEventRecordWithFlags_ptsz:
	jmp muEventRecordWithFlags_ptsz@PLT
	.size cuEventRecordWithFlags_ptsz, .-cuEventRecordWithFlags_ptsz
	.globl cuEventRecord_ptsz
	.type cuEventRecord_ptsz, @function
cuEventRecord_ptsz:
	jmp muEventRecord_ptsz@PLT
	.size cuEventRecord_ptsz, .-cuEventRecord_ptsz
	.globl cuEventSynchronize
	.type cuEventSynchronize, @function
cuEventSynchronize:
	jmp muEventSynchronize@PLT
	.size cuEventSynchronize, .-cuEventSynchronize
	.globl cuFuncGetAttribute
	.type cuFuncGetAttribute, @function
cuFuncGetAttribute:
	jmp muFuncGetAttribute@PLT
	.size cuFuncGetAttribute, .-cuFuncGetAttribute
	.globl cuFuncGetModule
	.type cuFuncGetModule, @function
cuFuncGetModule:
	jmp muFuncGetModule@PLT
	.size cuFuncGetModule, .-cuFuncGetModule
	.globl cuFuncSetAttribute
	.type cuFuncSetAttribute, @function
cuFuncSetAttribute:
	jmp muFuncSetAttribute@PLT
	.size cuFuncSetAttribute, .-cuFuncSetAttribute
	.globl cuFuncSetCacheConfig
	.type cuFuncSetCacheConfig, @function
cuFuncSetCacheConfig:
	jmp muFuncSetCacheConfig@PLT
	.size cuFuncSetCacheConfig, .-cuFuncSetCacheConfig
	.globl cuFuncSetSharedMemConfig
	.type cuFuncSetSharedMemConfig, @function
cuFuncSetSharedMemConfig:
	jmp muFuncSetSharedMemConfig@PLT
	.size cuFuncSetSharedMemConfig, .-cuFuncSetSharedMemConfig
	.globl cuGetErrorName
	.type cuGetErrorName, @function
cuGetErrorName:
	jmp muGetErrorName@PLT
	.size cuGetErrorName, .-cuGetErrorName
	.globl cuGetErrorString
	.type cuGetErrorString, @function
cuGetErrorString:
	jmp muGetErrorString@PLT
	.size cuGetErrorString, .-cuGetErrorString
	.globl cuGetProcAddress
	.type cuGetProcAddress, @function
cuGetProcAddress:
	jmp muGetProcAddress@PLT
	.size cuGetProcAddress, .-cuGetProcAddress
	.globl cuGraphAddChildGraphNode
	.type cuGraphAddChildGraphNode, @function
cuGraphAddChildGraphNode:
	jmp muGraphAddChildGraphNode@PLT
	.size cuGraphAddChildGraphNode, .-cuGraphAddChildGraphNode
	.globl cuGraphAddDependencies
	.type cuGraphAddDependencies, @function
cuGraphAddDependencies:
	jmp muGraphAddDependencies@PLT
	.size cuGraphAddDependencies, .-cuGraphAddDependencies
	.globl cuGraphAddEmptyNode
	.type cuGraphAddEmptyNode, @function
cuGraphAddEmptyNode:
	jmp muGraphAddEmptyNode@PLT
	.size cuGraphAddEmptyNode, .-cuGraphAddEmptyNode
	.globl cuGraphAddEventRecordNode
	.type cuGraphAddEventRecordNode, @function
cuGraphAddEventRecordNode:
	jmp muGraphAddEventRecordNode@PLT
	.size cuGraphAddEventRecordNode, .-cuGraphAddEventRecordNode
	.globl cuGraphAddEventWaitNode
	.type cuGraphAddEventWaitNode, @function
cuGraphAddEventWaitNode:
	jmp muGraphAddEventWaitNode@PLT
	.size cuGraphAddEventWaitNode, .-cuGraphAddEventWaitNode
	.globl cuGraphAddExternalSemaphoresSignalNode
	.type cuGraphAddExternalSemaphoresSignalNode, @function
cuGraphAddExternalSemaphoresSignalNode:
	jmp muGraphAddExternalSemaphoresSignalNode@PLT
	.size cuGraphAddExternalSemaphoresSignalNode, .-cuGraphAddExternalSemaphoresSignalNode
	.globl cuGraphAddExternalSemaphoresWaitNode
	.type cuGraphAddExternalSemaphoresWaitNode, @function
cuGraphAddExternalSemaphoresWaitNode:
	jmp muGraphAddExternalSemaphoresWaitNode@PLT
	.size cuGraphAddExternalSemaphoresWaitNode, .-cuGraphAddExternalSemaphoresWaitNode
	.globl cuGraphAddHostNode
	.type cuGraphAddHostNode, @function
cuGraphAddHostNode:
	jmp muGraphAddHostNode@PLT
	.size cuGraphAddHostNode, .-cuGraphAddHostNode
	.globl cuGraphAddKernelNode
	.type cuGraphAddKernelNode, @function
cuGraphAddKernelNode:
	jmp muGraphAddKernelNode@PLT
	.size cuGraphAddKernelNode, .-cuGraphAddKernelNode
	.globl cuGraphAddMemAllocNode
	.type cuGraphAddMemAllocNode, @function
cuGraphAddMemAllocNode:
	jmp muGraphAddMemAllocNode@PLT
	.size cuGraphAddMemAllocNode, .-cuGraphAddMemAllocNode
	.globl cuGraphAddMemAtomicNode
	.type cuGraphAddMemAtomicNode, @function
cuGraphAddMemAtomicNode:
	jmp muGraphAddMemAtomicNode@PLT
	.size cuGraphAddMemAtomicNode, .-cuGraphAddMemAtomicNode
	.globl cuGraphAddMemAtomicValueNode
	.type cuGraphAddMemAtomicValueNode, @function
cuGraphAddMemAtomicValueNode:
	jmp muGraphAddMemAtomicValueNode@PLT
	.size cuGraphAddMemAtomicValueNode, .-cuGraphAddMemAtomicValueNode
	.globl cuGraphAddMemFreeNode
	.type cuGraphAddMemFreeNode, @function
cuGraphAddMemFreeNode:
	jmp muGraphAddMemFreeNode@PLT
	.size cuGraphAddMemFreeNode, .-cuGraphAddMemFreeNode
	.globl cuGraphAddMemWaitWriteNode
	.type cuGraphAddMemWaitWriteNode, @function
cuGraphAddMemWaitWriteNode:
	jmp muGraphAddMemWaitWriteNode@PLT
	.size cuGraphAddMemWaitWriteNode, .-cuGraphAddMemWaitWriteNode
	.globl cuGraphAddMemcpyNode
	.type cuGraphAddMemcpyNode, @function
cuGraphAddMemcpyNode:
	jmp muGraphAddMemcpyNode@PLT
	.size cuGraphAddMemcpyNode, .-cuGraphAddMemcpyNode
	.globl cuGraphAddMemsetNode
	.type cuGraphAddMemsetNode, @function
cuGraphAddMemsetNode:
	jmp muGraphAddMemsetNode@PLT
	.size cuGraphAddMemsetNode, .-cuGraphAddMemsetNode
	.globl cuGraphChildGraphNodeGetGraph
	.type cuGraphChildGraphNodeGetGraph, @function
cuGraphChildGraphNodeGetGraph:
	jmp muGraphChildGraphNodeGetGraph@PLT
	.size cuGraphChildGraphNodeGetGraph, .-cuGraphChildGraphNodeGetGraph
	.globl cuGraphClone
	.type cuGraphClone, @function
cuGraphClone:
	jmp muGraphClone@PLT
	.size cuGraphClone, .-cuGraphClone
	.globl cuGraphCreate
	.type cuGraphCreate, @function
cuGraphCreate:
	jmp muGraphCreate@PLT
	.size cuGraphCreate, .-cuGraphCreate
	.globl cuGraphDestroy
	.type cuGraphDestroy, @function
cuGraphDestroy:
	jmp muGraphDestroy@PLT
	.size cuGraphDestroy, .-cuGraphDestroy
	.globl cuGraphDestroyNode
	.type cuGraphDestroyNode, @function
cuGraphDestroyNode:
	jmp muGraphDestroyNode@PLT
	.size cuGraphDestroyNode, .-cuGraphDestroyNode
	.globl cuGraphEventRecordNodeGetEvent
	.type cuGraphEventRecordNodeGetEvent, @function
cuGraphEventRecordNodeGetEvent:
	jmp muGraphEventRecordNodeGetEvent@PLT
	.size cuGraphEventRecordNodeGetEvent, .-cuGraphEventRecordNodeGetEvent
	.globl cuGraphEventRecordNodeSetEvent
	.type cuGraphEventRecordNodeSetEvent, @function
cuGraphEventRecordNodeSetEvent:
	jmp muGraphEventRecordNodeSetEvent@PLT
	.size cuGraphEventRecordNodeSetEvent, .-cuGraphEventRecordNodeSetEvent
	.globl cuGraphEventWaitNodeGetEvent
	.type cuGraphEventWaitNodeGetEvent, @function
cuGraphEventWaitNodeGetEvent:
	jmp muGraphEventWaitNodeGetEvent@PLT
	.size cuGraphEventWaitNodeGetEvent, .-cuGraphEventWaitNodeGetEvent
	.globl cuGraphEventWaitNodeSetEvent
	.type cuGraphEventWaitNodeSetEvent, @function
cuGraphEventWaitNodeSetEvent:
	jmp muGraphEventWaitNodeSetEvent@PLT
	.size cuGraphEventWaitNodeSetEvent, .-cuGraphEventWaitNodeSetEvent
	.globl cuGraphExecChildGraphNodeSetParams
	.type cuGraphExecChildGraphNodeSetParams, @function
cuGraphExecChildGraphNodeSetParams:
	jmp muGraphExecChildGraphNodeSetParams@PLT
	.size cuGraphExecChildGraphNodeSetParams, .-cuGraphExecChildGraphNodeSetParams
	.globl cuGraphExecDestroy
	.type cuGraphExecDestroy, @function
cuGraphExecDestroy:
	jmp muGraphExecDestroy@PLT
	.size cuGraphExecDestroy, .-cuGraphExecDestroy
	.globl cuGraphExecEventRecordNodeSetEvent
	.type cuGraphExecEventRecordNodeSetEvent, @function
cuGraphExecEventRecordNodeSetEvent:
	jmp muGraphExecEventRecordNodeSetEvent@PLT
	.size cuGraphExecEventRecordNodeSetEvent, .-cuGraphExecEventRecordNodeSetEvent
	.globl cuGraphExecEventWaitNodeSetEvent
	.type cuGraphExecEventWaitNodeSetEvent, @function
cuGraphExecEventWaitNodeSetEvent:
	jmp muGraphExecEventWaitNodeSetEvent@PLT
	.size cuGraphExecEventWaitNodeSetEvent, .-cuGraphExecEventWaitNodeSetEvent
	.globl cuGraphExecExternalSemaphoresSignalNodeSetParams
	.type cuGraphExecExternalSemaphoresSignalNodeSetParams, @function
cuGraphExecExternalSemaphoresSignalNodeSetParams:
	jmp muGraphExecExternalSemaphoresSignalNodeSetParams@PLT
	.size cuGraphExecExternalSemaphoresSignalNodeSetParams, .-cuGraphExecExternalSemaphoresSignalNodeSetParams
	.globl cuGraphExecExternalSemaphoresWaitNodeSetParams
	.type cuGraphExecExternalSemaphoresWaitNodeSetParams, @function
cuGraphExecExternalSemaphoresWaitNodeSetParams:
	jmp muGraphExecExternalSemaphoresWaitNodeSetParams@PLT
	.size cuGraphExecExternalSemaphoresWaitNodeSetParams, .-cuGraphExecExternalSemaphoresWaitNodeSetParams
	.globl cuGraphExecHostNodeSetParams
	.type cuGraphExecHostNodeSetParams, @function
cuGraphExecHostNodeSetParams:
	jmp muGraphExecHostNodeSetParams@PLT
	.size cuGraphExecHostNodeSetParams, .-cuGraphExecHostNodeSetParams
	.globl cuGraphExecKernelNodeSetParams
	.type cuGraphExecKernelNodeSetParams, @function
cuGraphExecKernelNodeSetParams:
	jmp muGraphExecKernelNodeSetParams@PLT
	.size cuGraphExecKernelNodeSetParams, .-cuGraphExecKernelNodeSetParams
	.globl cuGraphExecMemAtomicNodeSetParams
	.type cuGraphExecMemAtomicNodeSetParams, @function
cuGraphExecMemAtomicNodeSetParams:
	jmp muGraphExecMemAtomicNodeSetParams@PLT
	.size cuGraphExecMemAtomicNodeSetParams, .-cuGraphExecMemAtomicNodeSetParams
	.globl cuGraphExecMemAtomicValueNodeSetParams
	.type cuGraphExecMemAtomicValueNodeSetParams, @function
cuGraphExecMemAtomicValueNodeSetParams:
	jmp muGraphExecMemAtomicValueNodeSetParams@PLT
	.size cuGraphExecMemAtomicValueNodeSetParams, .-cuGraphExecMemAtomicValueNodeSetParams
	.globl cuGraphExecMemWaitWriteNodeSetParams
	.type cuGraphExecMemWaitWriteNodeSetParams, @function
cuGraphExecMemWaitWriteNodeSetParams:
	jmp muGraphExecMemWaitWriteNodeSetParams@PLT
	.size cuGraphExecMemWaitWriteNodeSetParams, .-cuGraphExecMemWaitWriteNodeSetParams
	.globl cuGraphExecMemcpyNodeSetParams
	.type cuGraphExecMemcpyNodeSetParams, @function
cuGraphExecMemcpyNodeSetParams:
	jmp muGraphExecMemcpyNodeSetParams@PLT
	.size cuGraphExecMemcpyNodeSetParams, .-cuGraphExecMemcpyNodeSetParams
	.globl cuGraphExecMemsetNodeSetParams
	.type cuGraphExecMemsetNodeSetParams, @function
cuGraphExecMemsetNodeSetParams:
	jmp muGraphExecMemsetNodeSetParams@PLT
	.size cuGraphExecMemsetNodeSetParams, .-cuGraphExecMemsetNodeSetParams
	.globl cuGraphExecUpdate
	.type cuGraphExecUpdate, @function
cuGraphExecUpdate:
	jmp muGraphExecUpdate@PLT
	.size cuGraphExecUpdate, .-cuGraphExecUpdate
	.globl cuGraphExternalSemaphoresSignalNodeGetParams
	.type cuGraphExternalSemaphoresSignalNodeGetParams, @function
cuGraphExternalSemaphoresSignalNodeGetParams:
	jmp muGraphExternalSemaphoresSignalNodeGetParams@PLT
	.size cuGraphExternalSemaphoresSignalNodeGetParams, .-cuGraphExternalSemaphoresSignalNodeGetParams
	.globl cuGraphExternalSemaphoresSignalNodeSetParams
	.type cuGraphExternalSemaphoresSignalNodeSetParams, @function
cuGraphExternalSemaphoresSignalNodeSetParams:
	jmp muGraphExternalSemaphoresSignalNodeSetParams@PLT
	.size cuGraphExternalSemaphoresSignalNodeSetParams, .-cuGraphExternalSemaphoresSignalNodeSetParams
	.globl cuGraphExternalSemaphoresWaitNodeGetParams
	.type cuGraphExternalSemaphoresWaitNodeGetParams, @function
cuGraphExternalSemaphoresWaitNodeGetParams:
	jmp muGraphExternalSemaphoresWaitNodeGetParams@PLT
	.size cuGraphExternalSemaphoresWaitNodeGetParams, .-cuGraphExternalSemaphoresWaitNodeGetParams
	.globl cuGraphExternalSemaphoresWaitNodeSetParams
	.type cuGraphExternalSemaphoresWaitNodeSetParams, @function
cuGraphExternalSemaphoresWaitNodeSetParams:
	jmp muGraphExternalSemaphoresWaitNodeSetParams@PLT
	.size cuGraphExternalSemaphoresWaitNodeSetParams, .-cuGraphExternalSemaphoresWaitNodeSetParams
	.globl cuGraphGetEdges
	.type cuGraphGetEdges, @function
cuGraphGetEdges:
	jmp muGraphGetEdges@PLT
	.size cuGraphGetEdges, .-cuGraphGetEdges
	.globl cuGraphGetNodes
	.type cuGraphGetNodes, @function
cuGraphGetNodes:
	jmp muGraphGetNodes@PLT
	.size cuGraphGetNodes, .-cuGraphGetNodes
	.globl cuGraphGetRootNodes
	.type cuGraphGetRootNodes, @function
cuGraphGetRootNodes:
	jmp muGraphGetRootNodes@PLT
	.size cuGraphGetRootNodes, .-cuGraphGetRootNodes
	.globl cuGraphHostNodeGetParams
	.type cuGraphHostNodeGetParams, @function
cuGraphHostNodeGetParams:
	jmp muGraphHostNodeGetParams@PLT
	.size cuGraphHostNodeGetParams, .-cuGraphHostNodeGetParams
	.globl cuGraphHostNodeSetParams
	.type cuGraphHostNodeSetParams, @function
cuGraphHostNodeSetParams:
	jmp muGraphHostNodeSetParams@PLT
	.size cuGraphHostNodeSetParams, .-cuGraphHostNodeSetParams
	.globl cuGraphInstantiate_v2
	.type cuGraphInstantiate_v2, @function
cuGraphInstantiate_v2:
	jmp muGraphInstantiate_v2@PLT
	.size cuGraphInstantiate_v2, .-cuGraphInstantiate_v2
	.globl cuGraphKernelNodeCopyAttributes
	.type cuGraphKernelNodeCopyAttributes, @function
cuGraphKernelNodeCopyAttributes:
	jmp muGraphKernelNodeCopyAttributes@PLT
	.size cuGraphKernelNodeCopyAttributes, .-cuGraphKernelNodeCopyAttributes
	.globl cuGraphKernelNodeGetAttribute
	.type cuGraphKernelNodeGetAttribute, @function
cuGraphKernelNodeGetAttribute:
	jmp muGraphKernelNodeGetAttribute@PLT
	.size cuGraphKernelNodeGetAttribute, .-cuGraphKernelNodeGetAttribute
	.globl cuGraphKernelNodeGetParams
	.type cuGraphKernelNodeGetParams, @function
cuGraphKernelNodeGetParams:
	jmp muGraphKernelNodeGetParams@PLT
	.size cuGraphKernelNodeGetParams, .-cuGraphKernelNodeGetParams
	.globl cuGraphKernelNodeSetAttribute
	.type cuGraphKernelNodeSetAttribute, @function
cuGraphKernelNodeSetAttribute:
	jmp muGraphKernelNodeSetAttribute@PLT
	.size cuGraphKernelNodeSetAttribute, .-cuGraphKernelNodeSetAttribute
	.globl cuGraphKernelNodeSetParams
	.type cuGraphKernelNodeSetParams, @function
cuGraphKernelNodeSetParams:
	jmp muGraphKernelNodeSetParams@PLT
	.size cuGraphKernelNodeSetParams, .-cuGraphKernelNodeSetParams
	.globl cuGraphLaunch
	.type cuGraphLaunch, @function
cuGraphLaunch:
	jmp muGraphLaunch@PLT
	.size cuGraphLaunch, .-cuGraphLaunch
	.globl cuGraphMemAtomicNodeGetParams
	.type cuGraphMemAtomicNodeGetParams, @function
cuGraphMemAtomicNodeGetParams:
	jmp muGraphMemAtomicNodeGetParams@PLT
	.size cuGraphMemAtomicNodeGetParams, .-cuGraphMemAtomicNodeGetParams
	.globl cuGraphMemAtomicNodeSetParams
	.type cuGraphMemAtomicNodeSetParams, @function
cuGraphMemAtomicNodeSetParams:
	jmp muGraphMemAtomicNodeSetParams@PLT
	.size cuGraphMemAtomicNodeSetParams, .-cuGraphMemAtomicNodeSetParams
	.globl cuGraphMemAtomicValueNodeGetParams
	.type cuGraphMemAtomicValueNodeGetParams, @function
cuGraphMemAtomicValueNodeGetParams:
	jmp muGraphMemAtomicValueNodeGetParams@PLT
	.size cuGraphMemAtomicValueNodeGetParams, .-cuGraphMemAtomicValueNodeGetParams
	.globl cuGraphMemAtomicValueNodeSetParams
	.type cuGraphMemAtomicValueNodeSetParams, @function
cuGraphMemAtomicValueNodeSetParams:
	jmp muGraphMemAtomicValueNodeSetParams@PLT
	.size cuGraphMemAtomicValueNodeSetParams, .-cuGraphMemAtomicValueNodeSetParams
	.globl cuGraphMemWaitWriteNodeGetParams
	.type cuGraphMemWaitWriteNodeGetParams, @function
cuGraphMemWaitWriteNodeGetParams:
	jmp muGraphMemWaitWriteNodeGetParams@PLT
	.size cuGraphMemWaitWriteNodeGetParams, .-cuGraphMemWaitWriteNodeGetParams
	.globl cuGraphMemWaitWriteNodeSetParams
	.type cuGraphMemWaitWriteNodeSetParams, @function
cuGraphMemWaitWriteNodeSetParams:
	jmp muGraphMemWaitWriteNodeSetParams@PLT
	.size cuGraphMemWaitWriteNodeSetParams, .-cuGraphMemWaitWriteNodeSetParams
	.globl cuGraphMemcpyNodeGetParams
	.type cuGraphMemcpyNodeGetParams, @function
cuGraphMemcpyNodeGetParams:
	jmp muGraphMemcpyNodeGetParams@PLT
	.size cuGraphMemcpyNodeGetParams, .-cuGraphMemcpyNodeGetParams
	.globl cuGraphMemcpyNodeSetParams
	.type cuGraphMemcpyNodeSetParams, @function
cuGraphMemcpyNodeSetParams:
	jmp muGraphMemcpyNodeSetParams@PLT
	.size cuGraphMemcpyNodeSetParams, .-cuGraphMemcpyNodeSetParams
	.globl cuGraphMemsetNodeGetParams
	.type cuGraphMemsetNodeGetParams, @function
cuGraphMemsetNodeGetParams:
	jmp muGraphMemsetNodeGetParams@PLT
	.size cuGraphMemsetNodeGetParams, .-cuGraphMemsetNodeGetParams
	.globl cuGraphMemsetNodeSetParams
	.type cuGraphMemsetNodeSetParams, @function
cuGraphMemsetNodeSetParams:
	jmp muGraphMemsetNodeSetParams@PLT
	.size cuGraphMemsetNodeSetParams, .-cuGraphMemsetNodeSetParams
	.globl cuGraphNodeFindInClone
	.type cuGraphNodeFindInClone, @function
cuGraphNodeFindInClone:
	jmp muGraphNodeFindInClone@PLT
	.size cuGraphNodeFindInClone, .-cuGraphNodeFindInClone
	.globl cuGraphNodeGetDependencies
	.type cuGraphNodeGetDependencies, @function
cuGraphNodeGetDependencies:
	jmp muGraphNodeGetDependencies@PLT
	.size cuGraphNodeGetDependencies, .-cuGraphNodeGetDependencies
	.globl cuGraphNodeGetDependentNodes
	.type cuGraphNodeGetDependentNodes, @function
cuGraphNodeGetDependentNodes:
	jmp muGraphNodeGetDependentNodes@PLT
	.size cuGraphNodeGetDependentNodes, .-cuGraphNodeGetDependentNodes
	.globl cuGraphNodeGetEnabled
	.type cuGraphNodeGetEnabled, @function
cuGraphNodeGetEnabled:
	jmp muGraphNodeGetEnabled@PLT
	.size cuGraphNodeGetEnabled, .-cuGraphNodeGetEnabled
	.globl cuGraphNodeGetType
	.type cuGraphNodeGetType, @function
cuGraphNodeGetType:
	jmp muGraphNodeGetType@PLT
	.size cuGraphNodeGetType, .-cuGraphNodeGetType
	.globl cuGraphNodeSetEnabled
	.type cuGraphNodeSetEnabled, @function
cuGraphNodeSetEnabled:
	jmp muGraphNodeSetEnabled@PLT
	.size cuGraphNodeSetEnabled, .-cuGraphNodeSetEnabled
	.globl cuGraphicsGLRegisterBuffer
	.type cuGraphicsGLRegisterBuffer, @function
cuGraphicsGLRegisterBuffer:
	jmp muGraphicsGLRegisterBuffer@PLT
	.size cuGraphicsGLRegisterBuffer, .-cuGraphicsGLRegisterBuffer
	.globl cuGraphicsMapResources
	.type cuGraphicsMapResources, @function
cuGraphicsMapResources:
	jmp muGraphicsMapResources@PLT
	.size cuGraphicsMapResources, .-cuGraphicsMapResources
	.globl cuGraphicsMapResources_ptsz
	.type cuGraphicsMapResources_ptsz, @function
cuGraphicsMapResources_ptsz:
	jmp muGraphicsMapResources_ptsz@PLT
	.size cuGraphicsMapResources_ptsz, .-cuGraphicsMapResources_ptsz
	.globl cuGraphicsResourceGetMappedPointer_v2
	.type cuGraphicsResourceGetMappedPointer_v2, @function
cuGraphicsResourceGetMappedPointer_v2:
	jmp muGraphicsResourceGetMappedPointer_v2@PLT
	.size cuGraphicsResourceGetMappedPointer_v2, .-cuGraphicsResourceGetMappedPointer_v2
	.globl cuGraphicsResourceSetMapFlags_v2
	.type cuGraphicsResourceSetMapFlags_v2, @function
cuGraphicsResourceSetMapFlags_v2:
	jmp muGraphicsResourceSetMapFlags_v2@PLT
	.size cuGraphicsResourceSetMapFlags_v2, .-cuGraphicsResourceSetMapFlags_v2
	.globl cuGraphicsUnmapResources
	.type cuGraphicsUnmapResources, @function
cuGraphicsUnmapResources:
	jmp muGraphicsUnmapResources@PLT
	.size cuGraphicsUnmapResources, .-cuGraphicsUnmapResources
	.globl cuGraphicsUnmapResources_ptsz
	.type cuGraphicsUnmapResources_ptsz, @function
cuGraphicsUnmapResources_ptsz:
	jmp muGraphicsUnmapResources_ptsz@PLT
	.size cuGraphicsUnmapResources_ptsz, .-cuGraphicsUnmapResources_ptsz
	.globl cuGraphicsUnregisterResource
	.type cuGraphicsUnregisterResource, @function
cuGraphicsUnregisterResource:
	jmp muGraphicsUnregisterResource@PLT
	.size cuGraphicsUnregisterResource, .-cuGraphicsUnregisterResource
	.globl cuInit
	.type cuInit, @function
cuInit:
	jmp muInit@PLT
	.size cuInit, .-cuInit
	.globl cuIpcCloseMemHandle
	.type cuIpcCloseMemHandle, @function
cuIpcCloseMemHandle:
	jmp muIpcCloseMemHandle@PLT
	.size cuIpcCloseMemHandle, .-cuIpcCloseMemHandle
	.globl cuIpcGetEventHandle
	.type cuIpcGetEventHandle, @function
cuIpcGetEventHandle:
	jmp muIpcGetEventHandle@PLT
	.size cuIpcGetEventHandle, .-cuIpcGetEventHandle
	.globl cuIpcGetMemHandle
	.type cuIpcGetMemHandle, @function
cuIpcGetMemHandle:
	jmp muIpcGetMemHandle@PLT
	.size cuIpcGetMemHandle, .-cuIpcGetMemHandle
	.globl cuIpcOpenEventHandle
	.type cuIpcOpenEventHandle, @function
cuIpcOpenEventHandle:
	jmp muIpcOpenEventHandle@PLT
	.size cuIpcOpenEventHandle, .-cuIpcOpenEventHandle
	.globl cuIpcOpenMemHandle_v2
	.type cuIpcOpenMemHandle_v2, @function
cuIpcOpenMemHandle_v2:
	jmp muIpcOpenMemHandle_v2@PLT
	.size cuIpcOpenMemHandle_v2, .-cuIpcOpenMemHandle_v2
	.globl cuLaunchHostFunc
	.type cuLaunchHostFunc, @function
cuLaunchHostFunc:
	jmp muLaunchHostFunc@PLT
	.size cuLaunchHostFunc, .-cuLaunchHostFunc
	.globl cuLaunchKernel
	.type cuLaunchKernel, @function
cuLaunchKernel:
	jmp muLaunchKernel@PLT
	.size cuLaunchKernel, .-cuLaunchKernel
	.globl cuLaunchKernelEx
	.type cuLaunchKernelEx, @function
cuLaunchKernelEx:
	jmp muLaunchKernelEx@PLT
	.size cuLaunchKernelEx, .-cuLaunchKernelEx
	.globl cuLaunchKernel_ptsz
	.type cuLaunchKernel_ptsz, @function
cuLaunchKernel_ptsz:
	jmp muLaunchKernel_ptsz@PLT
	.size cuLaunchKernel_ptsz, .-cuLaunchKernel_ptsz
	.globl cuMemAddressFree
	.type cuMemAddressFree, @function
cuMemAddressFree:
	jmp muMemAddressFree@PLT
	.size cuMemAddressFree, .-cuMemAddressFree
	.globl cuMemAddressReserve
	.type cuMemAddressReserve, @function
cuMemAddressReserve:
	jmp muMemAddressReserve@PLT
	.size cuMemAddressReserve, .-cuMemAddressReserve
	.globl cuMemAdvise
	.type cuMemAdvise, @function
cuMemAdvise:
	jmp muMemAdvise@PLT
	.size cuMemAdvise, .-cuMemAdvise
	.globl cuMemAllocHost_v2
	.type cuMemAllocHost_v2, @function
cuMemAllocHost_v2:
	jmp muMemAllocHost_v2@PLT
	.size cuMemAllocHost_v2, .-cuMemAllocHost_v2
	.globl cuMemAllocManaged
	.type cuMemAllocManaged, @function
cuMemAllocManaged:
	jmp muMemAllocManaged@PLT
	.size cuMemAllocManaged, .-cuMemAllocManaged
	.globl cuMemAllocPitch_v2
	.type cuMemAllocPitch_v2, @function
cuMemAllocPitch_v2:
	jmp muMemAllocPitch_v2@PLT
	.size cuMemAllocPitch_v2, .-cuMemAllocPitch_v2
	.globl cuMemAlloc_v2
	.type cuMemAlloc_v2, @function
cuMemAlloc_v2:
	jmp muMemAlloc_v2@PLT
	.size cuMemAlloc_v2, .-cuMemAlloc_v2
	.globl cuMemCreate
	.type cuMemCreate, @function
cuMemCreate:
	jmp muMemCreate@PLT
	.size cuMemCreate, .-cuMemCreate
	.globl cuMemExportToShareableHandle
	.type cuMemExportToShareableHandle, @function
cuMemExportToShareableHandle:
	jmp muMemExportToShareableHandle@PLT
	.size cuMemExportToShareableHandle, .-cuMemExportToShareableHandle
	.globl cuMemFreeHost
	.type cuMemFreeHost, @function
cuMemFreeHost:
	jmp muMemFreeHost@PLT
	.size cuMemFreeHost, .-cuMemFreeHost
	.globl cuMemFree_v2
	.type cuMemFree_v2, @function
cuMemFree_v2:
	jmp muMemFree_v2@PLT
	.size cuMemFree_v2, .-cuMemFree_v2
	.globl cuMemGetAccess
	.type cuMemGetAccess, @function
cuMemGetAccess:
	jmp muMemGetAccess@PLT
	.size cuMemGetAccess, .-cuMemGetAccess
	.globl cuMemGetAddressRange_v2
	.type cuMemGetAddressRange_v2, @function
cuMemGetAddressRange_v2:
	jmp muMemGetAddressRange_v2@PLT
	.size cuMemGetAddressRange_v2, .-cuMemGetAddressRange_v2
	.globl cuMemGetAllocationGranularity
	.type cuMemGetAllocationGranularity, @function
cuMemGetAllocationGranularity:
	jmp muMemGetAllocationGranularity@PLT
	.size cuMemGetAllocationGranularity, .-cuMemGetAllocationGranularity
	.globl cuMemGetAllocationPropertiesFromHandle
	.type cuMemGetAllocationPropertiesFromHandle, @function
cuMemGetAllocationPropertiesFromHandle:
	jmp muMemGetAllocationPropertiesFromHandle@PLT
	.size cuMemGetAllocationPropertiesFromHandle, .-cuMemGetAllocationPropertiesFromHandle
	.globl cuMemGetHandleForAddressRange
	.type cuMemGetHandleForAddressRange, @function
cuMemGetHandleForAddressRange:
	jmp muMemGetHandleForAddressRange@PLT
	.size cuMemGetHandleForAddressRange, .-cuMemGetHandleForAddressRange
	.globl cuMemGetInfo_v2
	.type cuMemGetInfo_v2, @function
cuMemGetInfo_v2:
	jmp muMemGetInfo_v2@PLT
	.size cuMemGetInfo_v2, .-cuMemGetInfo_v2
	.globl cuMemHostAlloc
	.type cuMemHostAlloc, @function
cuMemHostAlloc:
	jmp muMemHostAlloc@PLT
	.size cuMemHostAlloc, .-cuMemHostAlloc
	.globl cuMemHostGetDevicePointer_v2
	.type cuMemHostGetDevicePointer_v2, @function
cuMemHostGetDevicePointer_v2:
	jmp muMemHostGetDevicePointer_v2@PLT
	.size cuMemHostGetDevicePointer_v2, .-cuMemHostGetDevicePointer_v2
	.globl cuMemHostGetFlags
	.type cuMemHostGetFlags, @function
cuMemHostGetFlags:
	jmp muMemHostGetFlags@PLT
	.size cuMemHostGetFlags, .-cuMemHostGetFlags
	.globl cuMemHostRegister_v2
	.type cuMemHostRegister_v2, @function
cuMemHostRegister_v2:
	jmp muMemHostRegister_v2@PLT
	.size cuMemHostRegister_v2, .-cuMemHostRegister_v2
	.globl cuMemHostUnregister
	.type cuMemHostUnregister, @function
cuMemHostUnregister:
	jmp muMemHostUnregister@PLT
	.size cuMemHostUnregister, .-cuMemHostUnregister
	.globl cuMemImportFromShareableHandle
	.type cuMemImportFromShareableHandle, @function
cuMemImportFromShareableHandle:
	jmp muMemImportFromShareableHandle@PLT
	.size cuMemImportFromShareableHandle, .-cuMemImportFromShareableHandle
	.globl cuMemMap
	.type cuMemMap, @function
cuMemMap:
	jmp muMemMap@PLT
	.size cuMemMap, .-cuMemMap
	.globl cuMemRangeGetAttribute
	.type cuMemRangeGetAttribute, @function
cuMemRangeGetAttribute:
	jmp muMemRangeGetAttribute@PLT
	.size cuMemRangeGetAttribute, .-cuMemRangeGetAttribute
	.globl cuMemRangeGetAttributes
	.type cuMemRangeGetAttributes, @function
cuMemRangeGetAttributes:
	jmp muMemRangeGetAttributes@PLT
	.size cuMemRangeGetAttributes, .-cuMemRangeGetAttributes
	.globl cuMemRelease
	.type cuMemRelease, @function
cuMemRelease:
	jmp muMemRelease@PLT
	.size cuMemRelease, .-cuMemRelease
	.globl cuMemRetainAllocationHandle
	.type cuMemRetainAllocationHandle, @function
cuMemRetainAllocationHandle:
	jmp muMemRetainAllocationHandle@PLT
	.size cuMemRetainAllocationHandle, .-cuMemRetainAllocationHandle
	.globl cuMemSetAccess
	.type cuMemSetAccess, @function
cuMemSetAccess:
	jmp muMemSetAccess@PLT
	.size cuMemSetAccess, .-cuMemSetAccess
	.globl cuMemUnmap
	.type cuMemUnmap, @function
cuMemUnmap:
	jmp muMemUnmap@PLT
	.size cuMemUnmap, .-cuMemUnmap
	.globl cuMemcpy
	.type cuMemcpy, @function
cuMemcpy:
	jmp muMemcpy@PLT
	.size cuMemcpy, .-cuMemcpy
	.globl cuMemcpy2DAsync_v2
	.type cuMemcpy2DAsync_v2, @function
cuMemcpy2DAsync_v2:
	jmp muMemcpy2DAsync_v2@PLT
	.size cuMemcpy2DAsync_v2, .-cuMemcpy2DAsync_v2
	.globl cuMemcpy2DAsync_v2_ptsz
	.type cuMemcpy2DAsync_v2_ptsz, @function
cuMemcpy2DAsync_v2_ptsz:
	jmp muMemcpy2DAsync_v2_ptsz@PLT
	.size cuMemcpy2DAsync_v2_ptsz, .-cuMemcpy2DAsync_v2_ptsz
	.globl cuMemcpy2D_v2
	.type cuMemcpy2D_v2, @function
cuMemcpy2D_v2:
	jmp muMemcpy2D_v2@PLT
	.size cuMemcpy2D_v2, .-cuMemcpy2D_v2
	.globl cuMemcpy2D_v2_ptds
	.type cuMemcpy2D_v2_ptds, @function
cuMemcpy2D_v2_ptds:
	jmp muMemcpy2D_v2_ptds@PLT
	.size cuMemcpy2D_v2_ptds, .-cuMemcpy2D_v2_ptds
	.globl cuMemcpy3DAsync_v2
	.type cuMemcpy3DAsync_v2, @function
cuMemcpy3DAsync_v2:
	jmp muMemcpy3DAsync_v2@PLT
	.size cuMemcpy3DAsync_v2, .-cuMemcpy3DAsync_v2
	.globl cuMemcpy3DAsync_v2_ptsz
	.type cuMemcpy3DAsync_v2_ptsz, @function
cuMemcpy3DAsync_v2_ptsz:
	jmp muMemcpy3DAsync_v2_ptsz@PLT
	.size cuMemcpy3DAsync_v2_ptsz, .-cuMemcpy3DAsync_v2_ptsz
	.globl cuMemcpy3D_v2
	.type cuMemcpy3D_v2, @function
cuMemcpy3D_v2:
	jmp muMemcpy3D_v2@PLT
	.size cuMemcpy3D_v2, .-cuMemcpy3D_v2
	.globl cuMemcpy3D_v2_ptds
	.type cuMemcpy3D_v2_ptds, @function
cuMemcpy3D_v2_ptds:
	jmp muMemcpy3D_v2_ptds@PLT
	.size cuMemcpy3D_v2_ptds, .-cuMemcpy3D_v2_ptds
	.globl cuMemcpyAsync
	.type cuMemcpyAsync, @function
cuMemcpyAsync:
	jmp muMemcpyAsync@PLT
	.size cuMemcpyAsync, .-cuMemcpyAsync
	.globl cuMemcpyAsync_ptsz
	.type cuMemcpyAsync_ptsz, @function
cuMemcpyAsync_ptsz:
	jmp muMemcpyAsync_ptsz@PLT
	.size cuMemcpyAsync_ptsz, .-cuMemcpyAsync_ptsz
	.globl cuMemcpyAtoHAsync_v2
	.type cuMemcpyAtoHAsync_v2, @function
cuMemcpyAtoHAsync_v2:
	jmp muMemcpyAtoHAsync_v2@PLT
	.size cuMemcpyAtoHAsync_v2, .-cuMemcpyAtoHAsync_v2
	.globl cuMemcpyAtoH_v2
	.type cuMemcpyAtoH_v2, @function
cuMemcpyAtoH_v2:
	jmp muMemcpyAtoH_v2@PLT
	.size cuMemcpyAtoH_v2, .-cuMemcpyAtoH_v2
	.globl cuMemcpyDtoDAsync_v2
	.type cuMemcpyDtoDAsync_v2, @function
cuMemcpyDtoDAsync_v2:
	jmp muMemcpyDtoDAsync_v2@PLT
	.size cuMemcpyDtoDAsync_v2, .-cuMemcpyDtoDAsync_v2
	.globl cuMemcpyDtoDAsync_v2_ptsz
	.type cuMemcpyDtoDAsync_v2_ptsz, @function
cuMemcpyDtoDAsync_v2_ptsz:
	jmp muMemcpyDtoDAsync_v2_ptsz@PLT
	.size cuMemcpyDtoDAsync_v2_ptsz, .-cuMemcpyDtoDAsync_v2_ptsz
	.globl cuMemcpyDtoD_v2
	.type cuMemcpyDtoD_v2, @function
cuMemcpyDtoD_v2:
	jmp muMemcpyDtoD_v2@PLT
	.size cuMemcpyDtoD_v2, .-cuMemcpyDtoD_v2
	.globl cuMemcpyDtoD_v2_ptds
	.type cuMemcpyDtoD_v2_ptds, @function
cuMemcpyDtoD_v2_ptds:
	jmp muMemcpyDtoD_v2_ptds@PLT
	.size cuMemcpyDtoD_v2_ptds, .-cuMemcpyDtoD_v2_ptds
	.globl cuMemcpyDtoHAsync_v2
	.type cuMemcpyDtoHAsync_v2, @function
cuMemcpyDtoHAsync_v2:
	jmp muMemcpyDtoHAsync_v2@PLT
	.size cuMemcpyDtoHAsync_v2, .-cuMemcpyDtoHAsync_v2
	.globl cuMemcpyDtoHAsync_v2_ptsz
	.type cuMemcpyDtoHAsync_v2_ptsz, @function
cuMemcpyDtoHAsync_v2_ptsz:
	jmp muMemcpyDtoHAsync_v2_ptsz@PLT
	.size cuMemcpyDtoHAsync_v2_ptsz, .-cuMemcpyDtoHAsync_v2_ptsz
	.globl cuMemcpyDtoH_v2
	.type cuMemcpyDtoH_v2, @function
cuMemcpyDtoH_v2:
	jmp muMemcpyDtoH_v2@PLT
	.size cuMemcpyDtoH_v2, .-cuMemcpyDtoH_v2
	.globl cuMemcpyDtoH_v2_ptds
	.type cuMemcpyDtoH_v2_ptds, @function
cuMemcpyDtoH_v2_ptds:
	jmp muMemcpyDtoH_v2_ptds@PLT
	.size cuMemcpyDtoH_v2_ptds, .-cuMemcpyDtoH_v2_ptds
	.globl cuMemcpyHtoAAsync_v2
	.type cuMemcpyHtoAAsync_v2, @function
cuMemcpyHtoAAsync_v2:
	jmp muMemcpyHtoAAsync_v2@PLT
	.size cuMemcpyHtoAAsync_v2, .-cuMemcpyHtoAAsync_v2
	.globl cuMemcpyHtoA_v2
	.type cuMemcpyHtoA_v2, @function
cuMemcpyHtoA_v2:
	jmp muMemcpyHtoA_v2@PLT
	.size cuMemcpyHtoA_v2, .-cuMemcpyHtoA_v2
	.globl cuMemcpyHtoDAsync_v2
	.type cuMemcpyHtoDAsync_v2, @function
cuMemcpyHtoDAsync_v2:
	jmp muMemcpyHtoDAsync_v2@PLT
	.size cuMemcpyHtoDAsync_v2, .-cuMemcpyHtoDAsync_v2
	.globl cuMemcpyHtoDAsync_v2_ptsz
	.type cuMemcpyHtoDAsync_v2_ptsz, @function
cuMemcpyHtoDAsync_v2_ptsz:
	jmp muMemcpyHtoDAsync_v2_ptsz@PLT
	.size cuMemcpyHtoDAsync_v2_ptsz, .-cuMemcpyHtoDAsync_v2_ptsz
	.globl cuMemcpyHtoD_v2
	.type cuMemcpyHtoD_v2, @function
cuMemcpyHtoD_v2:
	jmp muMemcpyHtoD_v2@PLT
	.size cuMemcpyHtoD_v2, .-cuMemcpyHtoD_v2
	.globl cuMemcpyHtoD_v2_ptds
	.type cuMemcpyHtoD_v2_ptds, @function
cuMemcpyHtoD_v2_ptds:
	jmp muMemcpyHtoD_v2_ptds@PLT
	.size cuMemcpyHtoD_v2_ptds, .-cuMemcpyHtoD_v2_ptds
	.globl cuMemcpyPeer
	.type cuMemcpyPeer, @function
cuMemcpyPeer:
	jmp muMemcpyPeer@PLT
	.size cuMemcpyPeer, .-cuMemcpyPeer
	.globl cuMemcpyPeerAsync
	.type cuMemcpyPeerAsync, @function
cuMemcpyPeerAsync:
	jmp muMemcpyPeerAsync@PLT
	.size cuMemcpyPeerAsync, .-cuMemcpyPeerAsync
	.globl cuMemcpy_ptds
	.type cuMemcpy_ptds, @function
cuMemcpy_ptds:
	jmp muMemcpy_ptds@PLT
	.size cuMemcpy_ptds, .-cuMemcpy_ptds
	.globl cuMemoryAtomicAsync
	.type cuMemoryAtomicAsync, @function
cuMemoryAtomicAsync:
	jmp muMemoryAtomicAsync@PLT
	.size cuMemoryAtomicAsync, .-cuMemoryAtomicAsync
	.globl cuMemoryAtomicValueAsync
	.type cuMemoryAtomicValueAsync, @function
cuMemoryAtomicValueAsync:
	jmp muMemoryAtomicValueAsync@PLT
	.size cuMemoryAtomicValueAsync, .-cuMemoryAtomicValueAsync
	.globl cuMemsetD16Async
	.type cuMemsetD16Async, @function
cuMemsetD16Async:
	jmp muMemsetD16Async@PLT
	.size cuMemsetD16Async, .-cuMemsetD16Async
	.globl cuMemsetD16Async_ptsz
	.type cuMemsetD16Async_ptsz, @function
cuMemsetD16Async_ptsz:
	jmp muMemsetD16Async_ptsz@PLT
	.size cuMemsetD16Async_ptsz, .-cuMemsetD16Async_ptsz
	.globl cuMemsetD16_v2
	.type cuMemsetD16_v2, @function
cuMemsetD16_v2:
	jmp muMemsetD16_v2@PLT
	.size cuMemsetD16_v2, .-cuMemsetD16_v2
	.globl cuMemsetD16_v2_ptds
	.type cuMemsetD16_v2_ptds, @function
cuMemsetD16_v2_ptds:
	jmp muMemsetD16_v2_ptds@PLT
	.size cuMemsetD16_v2_ptds, .-cuMemsetD16_v2_ptds
	.globl cuMemsetD2D16Async
	.type cuMemsetD2D16Async, @function
cuMemsetD2D16Async:
	jmp muMemsetD2D16Async@PLT
	.size cuMemsetD2D16Async, .-cuMemsetD2D16Async
	.globl cuMemsetD2D16Async_ptsz
	.type cuMemsetD2D16Async_ptsz, @function
cuMemsetD2D16Async_ptsz:
	jmp muMemsetD2D16Async_ptsz@PLT
	.size cuMemsetD2D16Async_ptsz, .-cuMemsetD2D16Async_ptsz
	.globl cuMemsetD2D16_v2
	.type cuMemsetD2D16_v2, @function
cuMemsetD2D16_v2:
	jmp muMemsetD2D16_v2@PLT
	.size cuMemsetD2D16_v2, .-cuMemsetD2D16_v2
	.globl cuMemsetD2D16_v2_ptds
	.type cuMemsetD2D16_v2_ptds, @function
cuMemsetD2D16_v2_ptds:
	jmp muMemsetD2D16_v2_ptds@PLT
	.size cuMemsetD2D16_v2_ptds, .-cuMemsetD2D16_v2_ptds
	.globl cuMemsetD2D32Async
	.type cuMemsetD2D32Async, @function
cuMemsetD2D32Async:
	jmp muMemsetD2D32Async@PLT
	.size cuMemsetD2D32Async, .-cuMemsetD2D32Async
	.globl cuMemsetD2D32Async_ptsz
	.type cuMemsetD2D32Async_ptsz, @function
cuMemsetD2D32Async_ptsz:
	jmp muMemsetD2D32Async_ptsz@PLT
	.size cuMemsetD2D32Async_ptsz, .-cuMemsetD2D32Async_ptsz
	.globl cuMemsetD2D32_v2
	.type cuMemsetD2D32_v2, @function
cuMemsetD2D32_v2:
	jmp muMemsetD2D32_v2@PLT
	.size cuMemsetD2D32_v2, .-cuMemsetD2D32_v2
	.globl cuMemsetD2D32_v2_ptds
	.type cuMemsetD2D32_v2_ptds, @function
cuMemsetD2D32_v2_ptds:
	jmp muMemsetD2D32_v2_ptds@PLT
	.size cuMemsetD2D32_v2_ptds, .-cuMemsetD2D32_v2_ptds
	.globl cuMemsetD2D8Async
	.type cuMemsetD2D8Async, @function
cuMemsetD2D8Async:
	jmp muMemsetD2D8Async@PLT
	.size cuMemsetD2D8Async, .-cuMemsetD2D8Async
	.globl cuMemsetD2D8Async_ptsz
	.type cuMemsetD2D8Async_ptsz, @function
cuMemsetD2D8Async_ptsz:
	jmp muMemsetD2D8Async_ptsz@PLT
	.size cuMemsetD2D8Async_ptsz, .-cuMemsetD2D8Async_ptsz
	.globl cuMemsetD2D8_v2
	.type cuMemsetD2D8_v2, @function
cuMemsetD2D8_v2:
	jmp muMemsetD2D8_v2@PLT
	.size cuMemsetD2D8_v2, .-cuMemsetD2D8_v2
	.globl cuMemsetD2D8_v2_ptds
	.type cuMemsetD2D8_v2_ptds, @function
cuMemsetD2D8_v2_ptds:
	jmp muMemsetD2D8_v2_ptds@PLT
	.size cuMemsetD2D8_v2_ptds, .-cuMemsetD2D8_v2_ptds
	.globl cuMemsetD32Async
	.type cuMemsetD32Async, @function
cuMemsetD32Async:
	jmp muMemsetD32Async@PLT
	.size cuMemsetD32Async, .-cuMemsetD32Async
	.globl cuMemsetD32Async_ptsz
	.type cuMemsetD32Async_ptsz, @function
cuMemsetD32Async_ptsz:
	jmp muMemsetD32Async_ptsz@PLT
	.size cuMemsetD32Async_ptsz, .-cuMemsetD32Async_ptsz
	.globl cuMemsetD32_v2
	.type cuMemsetD32_v2, @function
cuMemsetD32_v2:
	jmp muMemsetD32_v2@PLT
	.size cuMemsetD32_v2, .-cuMemsetD32_v2
	.globl cuMemsetD32_v2_ptds
	.type cuMemsetD32_v2_ptds, @function
cuMemsetD32_v2_ptds:
	jmp muMemsetD32_v2_ptds@PLT
	.size cuMemsetD32_v2_ptds, .-cuMemsetD32_v2_ptds
	.globl cuMemsetD8Async
	.type cuMemsetD8Async, @function
cuMemsetD8Async:
	jmp muMemsetD8Async@PLT
	.size cuMemsetD8Async, .-cuMemsetD8Async
	.globl cuMemsetD8Async_ptsz
	.type cuMemsetD8Async_ptsz, @function
cuMemsetD8Async_ptsz:
	jmp muMemsetD8Async_ptsz@PLT
	.size cuMemsetD8Async_ptsz, .-cuMemsetD8Async_ptsz
	.globl cuMemsetD8_v2
	.type cuMemsetD8_v2, @function
cuMemsetD8_v2:
	jmp muMemsetD8_v2@PLT
	.size cuMemsetD8_v2, .-cuMemsetD8_v2
	.globl cuMemsetD8_v2_ptds
	.type cuMemsetD8_v2_ptds, @function
cuMemsetD8_v2_ptds:
	jmp muMemsetD8_v2_ptds@PLT
	.size cuMemsetD8_v2_ptds, .-cuMemsetD8_v2_ptds
	.globl cuMipmappedArrayCreate
	.type cuMipmappedArrayCreate, @function
cuMipmappedArrayCreate:
	jmp muMipmappedArrayCreate@PLT
	.size cuMipmappedArrayCreate, .-cuMipmappedArrayCreate
	.globl cuMipmappedArrayDestroy
	.type cuMipmappedArrayDestroy, @function
cuMipmappedArrayDestroy:
	jmp muMipmappedArrayDestroy@PLT
	.size cuMipmappedArrayDestroy, .-cuMipmappedArrayDestroy
	.globl cuMipmappedArrayGetLevel
	.type cuMipmappedArrayGetLevel, @function
cuMipmappedArrayGetLevel:
	jmp muMipmappedArrayGetLevel@PLT
	.size cuMipmappedArrayGetLevel, .-cuMipmappedArrayGetLevel
	.globl cuModuleGetFunction
	.type cuModuleGetFunction, @function
cuModuleGetFunction:
	jmp muModuleGetFunction@PLT
	.size cuModuleGetFunction, .-cuModuleGetFunction
	.globl cuModuleGetGlobal_v2
	.type cuModuleGetGlobal_v2, @function
cuModuleGetGlobal_v2:
	jmp muModuleGetGlobal_v2@PLT
	.size cuModuleGetGlobal_v2, .-cuModuleGetGlobal_v2
	.globl cuModuleGetSurfRef
	.type cuModuleGetSurfRef, @function
cuModuleGetSurfRef:
	jmp muModuleGetSurfRef@PLT
	.size cuModuleGetSurfRef, .-cuModuleGetSurfRef
	.globl cuModuleGetTexRef
	.type cuModuleGetTexRef, @function
cuModuleGetTexRef:
	jmp muModuleGetTexRef@PLT
	.size cuModuleGetTexRef, .-cuModuleGetTexRef
	.globl cuModuleLoad
	.type cuModuleLoad, @function
cuModuleLoad:
	jmp muModuleLoad@PLT
	.size cuModuleLoad, .-cuModuleLoad
	.globl cuModuleLoadData
	.type cuModuleLoadData, @function
cuModuleLoadData:
	jmp muModuleLoadData@PLT
	.size cuModuleLoadData, .-cuModuleLoadData
	.globl cuModuleLoadDataEx
	.type cuModuleLoadDataEx, @function
cuModuleLoadDataEx:
	jmp muModuleLoadDataEx@PLT
	.size cuModuleLoadDataEx, .-cuModuleLoadDataEx
	.globl cuModuleLoadFatBinary
	.type cuModuleLoadFatBinary, @function
cuModuleLoadFatBinary:
	jmp muModuleLoadFatBinary@PLT
	.size cuModuleLoadFatBinary, .-cuModuleLoadFatBinary
	.globl cuModuleUnload
	.type cuModuleUnload, @function
cuModuleUnload:
	jmp muModuleUnload@PLT
	.size cuModuleUnload, .-cuModuleUnload
	.globl cuOccupancyMaxActiveBlocksPerMultiprocessor
	.type cuOccupancyMaxActiveBlocksPerMultiprocessor, @function
cuOccupancyMaxActiveBlocksPerMultiprocessor:
	jmp muOccupancyMaxActiveBlocksPerMultiprocessor@PLT
	.size cuOccupancyMaxActiveBlocksPerMultiprocessor, .-cuOccupancyMaxActiveBlocksPerMultiprocessor
	.globl cuOccupancyMaxActiveBlocksPerMultiprocessorWithFlags
	.type cuOccupancyMaxActiveBlocksPerMultiprocessorWithFlags, @function
cuOccupancyMaxActiveBlocksPerMultiprocessorWithFlags:
	jmp muOccupancyMaxActiveBlocksPerMultiprocessorWithFlags@PLT
	.size cuOccupancyMaxActiveBlocksPerMultiprocessorWithFlags, .-cuOccupancyMaxActiveBlocksPerMultiprocessorWithFlags
	.globl cuOccupancyMaxPotentialBlockSize
	.type cuOccupancyMaxPotentialBlockSize, @function
cuOccupancyMaxPotentialBlockSize:
	jmp muOccupancyMaxPotentialBlockSize@PLT
	.size cuOccupancyMaxPotentialBlockSize, .-cuOccupancyMaxPotentialBlockSize
	.globl cuOccupancyMaxPotentialBlockSizeWithFlags
	.type cuOccupancyMaxPotentialBlockSizeWithFlags, @function
cuOccupancyMaxPotentialBlockSizeWithFlags:
	jmp muOccupancyMaxPotentialBlockSizeWithFlags@PLT
	.size cuOccupancyMaxPotentialBlockSizeWithFlags, .-cuOccupancyMaxPotentialBlockSizeWithFlags
	.globl cuPointerGetAttribute
	.type cuPointerGetAttribute, @function
cuPointerGetAttribute:
	jmp muPointerGetAttribute@PLT
	.size cuPointerGetAttribute, .-cuPointerGetAttribute
	.globl cuPointerGetAttributes
	.type cuPointerGetAttributes, @function
cuPointerGetAttributes:
	jmp muPointerGetAttributes@PLT
	.size cuPointerGetAttributes, .-cuPointerGetAttributes
	.globl cuProfilerStart
	.type cuProfilerStart, @function
cuProfilerStart:
	jmp muProfilerStart@PLT
	.size cuProfilerStart, .-cuProfilerStart
	.globl cuProfilerStop
	.type cuProfilerStop, @function
cuProfilerStop:
	jmp muProfilerStop@PLT
	.size cuProfilerStop, .-cuProfilerStop
	.globl cuStreamAddCallback
	.type cuStreamAddCallback, @function
cuStreamAddCallback:
	jmp muStreamAddCallback@PLT
	.size cuStreamAddCallback, .-cuStreamAddCallback
	.globl cuStreamAddCallback_ptsz
	.type cuStreamAddCallback_ptsz, @function
cuStreamAddCallback_ptsz:
	jmp muStreamAddCallback_ptsz@PLT
	.size cuStreamAddCallback_ptsz, .-cuStreamAddCallback_ptsz
	.globl cuStreamAttachMemAsync
	.type cuStreamAttachMemAsync, @function
cuStreamAttachMemAsync:
	jmp muStreamAttachMemAsync@PLT
	.size cuStreamAttachMemAsync, .-cuStreamAttachMemAsync
	.globl cuStreamAttachMemAsync_ptsz
	.type cuStreamAttachMemAsync_ptsz, @function
cuStreamAttachMemAsync_ptsz:
	jmp muStreamAttachMemAsync_ptsz@PLT
	.size cuStreamAttachMemAsync_ptsz, .-cuStreamAttachMemAsync_ptsz
	.globl cuStreamBeginCapture_v2
	.type cuStreamBeginCapture_v2, @function
cuStreamBeginCapture_v2:
	jmp muStreamBeginCapture_v2@PLT
	.size cuStreamBeginCapture_v2, .-cuStreamBeginCapture_v2
	.globl cuStreamCopyAttributes
	.type cuStreamCopyAttributes, @function
cuStreamCopyAttributes:
	jmp muStreamCopyAttributes@PLT
	.size cuStreamCopyAttributes, .-cuStreamCopyAttributes
	.globl cuStreamCreate
	.type cuStreamCreate, @function
cuStreamCreate:
	jmp muStreamCreate@PLT
	.size cuStreamCreate, .-cuStreamCreate
	.globl cuStreamCreateWithPriority
	.type cuStreamCreateWithPriority, @function
cuStreamCreateWithPriority:
	jmp muStreamCreateWithPriority@PLT
	.size cuStreamCreateWithPriority, .-cuStreamCreateWithPriority
	.globl cuStreamDestroy_v2
	.type cuStreamDestroy_v2, @function
cuStreamDestroy_v2:
	jmp muStreamDestroy_v2@PLT
	.size cuStreamDestroy_v2, .-cuStreamDestroy_v2
	.globl cuStreamEndCapture
	.type cuStreamEndCapture, @function
cuStreamEndCapture:
	jmp muStreamEndCapture@PLT
	.size cuStreamEndCapture, .-cuStreamEndCapture
	.globl cuStreamGetAttribute
	.type cuStreamGetAttribute, @function
cuStreamGetAttribute:
	jmp muStreamGetAttribute@PLT
	.size cuStreamGetAttribute, .-cuStreamGetAttribute
	.globl cuStreamGetCtx
	.type cuStreamGetCtx, @function
cuStreamGetCtx:
	jmp muStreamGetCtx@PLT
	.size cuStreamGetCtx, .-cuStreamGetCtx
	.globl cuStreamGetCtx_ptsz
	.type cuStreamGetCtx_ptsz, @function
cuStreamGetCtx_ptsz:
	jmp muStreamGetCtx_ptsz@PLT
	.size cuStreamGetCtx_ptsz, .-cuStreamGetCtx_ptsz
	.globl cuStreamGetFlags
	.type cuStreamGetFlags, @function
cuStreamGetFlags:
	jmp muStreamGetFlags@PLT
	.size cuStreamGetFlags, .-cuStreamGetFlags
	.globl cuStreamGetFlags_ptsz
	.type cuStreamGetFlags_ptsz, @function
cuStreamGetFlags_ptsz:
	jmp muStreamGetFlags_ptsz@PLT
	.size cuStreamGetFlags_ptsz, .-cuStreamGetFlags_ptsz
	.globl cuStreamGetPriority
	.type cuStreamGetPriority, @function
cuStreamGetPriority:
	jmp muStreamGetPriority@PLT
	.size cuStreamGetPriority, .-cuStreamGetPriority
	.globl cuStreamGetPriority_ptsz
	.type cuStreamGetPriority_ptsz, @function
cuStreamGetPriority_ptsz:
	jmp muStreamGetPriority_ptsz@PLT
	.size cuStreamGetPriority_ptsz, .-cuStreamGetPriority_ptsz
	.globl cuStreamQuery
	.type cuStreamQuery, @function
cuStreamQuery:
	jmp muStreamQuery@PLT
	.size cuStreamQuery, .-cuStreamQuery
	.globl cuStreamQuery_ptsz
	.type cuStreamQuery_ptsz, @function
cuStreamQuery_ptsz:
	jmp muStreamQuery_ptsz@PLT
	.size cuStreamQuery_ptsz, .-cuStreamQuery_ptsz
	.globl cuStreamSetAttribute
	.type cuStreamSetAttribute, @function
cuStreamSetAttribute:
	jmp muStreamSetAttribute@PLT
	.size cuStreamSetAttribute, .-cuStreamSetAttribute
	.globl cuStreamSynchronize
	.type cuStreamSynchronize, @function
cuStreamSynchronize:
	jmp muStreamSynchronize@PLT
	.size cuStreamSynchronize, .-cuStreamSynchronize
	.globl cuStreamSynchronize_ptsz
	.type cuStreamSynchronize_ptsz, @function
cuStreamSynchronize_ptsz:
	jmp muStreamSynchronize_ptsz@PLT
	.size cuStreamSynchronize_ptsz, .-cuStreamSynchronize_ptsz
	.globl cuStreamWaitEvent
	.type cuStreamWaitEvent, @function
cuStreamWaitEvent:
	jmp muStreamWaitEvent@PLT
	.size cuStreamWaitEvent, .-cuStreamWaitEvent
	.globl cuStreamWaitEvent_ptsz
	.type cuStreamWaitEvent_ptsz, @function
cuStreamWaitEvent_ptsz:
	jmp muStreamWaitEvent_ptsz@PLT
	.size cuStreamWaitEvent_ptsz, .-cuStreamWaitEvent_ptsz
	.globl cuStreamWaitValue64
	.type cuStreamWaitValue64, @function
cuStreamWaitValue64:
	jmp muStreamWaitValue64@PLT
	.size cuStreamWaitValue64, .-cuStreamWaitValue64
	.globl cuStreamWriteValue64
	.type cuStreamWriteValue64, @function
cuStreamWriteValue64:
	jmp muStreamWriteValue64@PLT
	.size cuStreamWriteValue64, .-cuStreamWriteValue64
	.globl cuSurfObjectCreate
	.type cuSurfObjectCreate, @function
cuSurfObjectCreate:
	jmp muSurfObjectCreate@PLT
	.size cuSurfObjectCreate, .-cuSurfObjectCreate
	.globl cuSurfObjectDestroy
	.type cuSurfObjectDestroy, @function
cuSurfObjectDestroy:
	jmp muSurfObjectDestroy@PLT
	.size cuSurfObjectDestroy, .-cuSurfObjectDestroy
	.globl cuSurfObjectGetResourceDesc
	.type cuSurfObjectGetResourceDesc, @function
cuSurfObjectGetResourceDesc:
	jmp muSurfObjectGetResourceDesc@PLT
	.size cuSurfObjectGetResourceDesc, .-cuSurfObjectGetResourceDesc
	.globl cuSurfRefGetArray
	.type cuSurfRefGetArray, @function
cuSurfRefGetArray:
	jmp muSurfRefGetArray@PLT
	.size cuSurfRefGetArray, .-cuSurfRefGetArray
	.globl cuSurfRefSetArray
	.type cuSurfRefSetArray, @function
cuSurfRefSetArray:
	jmp muSurfRefSetArray@PLT
	.size cuSurfRefSetArray, .-cuSurfRefSetArray
	.globl cuTensorDescriptorEncode
	.type cuTensorDescriptorEncode, @function
cuTensorDescriptorEncode:
	jmp muTensorDescriptorEncode@PLT
	.size cuTensorDescriptorEncode, .-cuTensorDescriptorEncode
	.globl cuTensorDescriptorReplaceAddress
	.type cuTensorDescriptorReplaceAddress, @function
cuTensorDescriptorReplaceAddress:
	jmp muTensorDescriptorReplaceAddress@PLT
	.size cuTensorDescriptorReplaceAddress, .-cuTensorDescriptorReplaceAddress
	.globl cuTensorDirectConvEncode
	.type cuTensorDirectConvEncode, @function
cuTensorDirectConvEncode:
	jmp muTensorDirectConvEncode@PLT
	.size cuTensorDirectConvEncode, .-cuTensorDirectConvEncode
	.globl cuTensorIm2colConvParamEncode
	.type cuTensorIm2colConvParamEncode, @function
cuTensorIm2colConvParamEncode:
	jmp muTensorIm2colConvParamEncode@PLT
	.size cuTensorIm2colConvParamEncode, .-cuTensorIm2colConvParamEncode
	.globl cuTexObjectCreate
	.type cuTexObjectCreate, @function
cuTexObjectCreate:
	jmp muTexObjectCreate@PLT
	.size cuTexObjectCreate, .-cuTexObjectCreate
	.globl cuTexObjectDestroy
	.type cuTexObjectDestroy, @function
cuTexObjectDestroy:
	jmp muTexObjectDestroy@PLT
	.size cuTexObjectDestroy, .-cuTexObjectDestroy
	.globl cuTexObjectGetResourceDesc
	.type cuTexObjectGetResourceDesc, @function
cuTexObjectGetResourceDesc:
	jmp muTexObjectGetResourceDesc@PLT
	.size cuTexObjectGetResourceDesc, .-cuTexObjectGetResourceDesc
	.globl cuTexObjectGetResourceViewDesc
	.type cuTexObjectGetResourceViewDesc, @function
cuTexObjectGetResourceViewDesc:
	jmp muTexObjectGetResourceViewDesc@PLT
	.size cuTexObjectGetResourceViewDesc, .-cuTexObjectGetResourceViewDesc
	.globl cuTexObjectGetTextureDesc
	.type cuTexObjectGetTextureDesc, @function
cuTexObjectGetTextureDesc:
	jmp muTexObjectGetTextureDesc@PLT
	.size cuTexObjectGetTextureDesc, .-cuTexObjectGetTextureDesc
	.globl cuTexRefCreate
	.type cuTexRefCreate, @function
cuTexRefCreate:
	jmp muTexRefCreate@PLT
	.size cuTexRefCreate, .-cuTexRefCreate
	.globl cuTexRefDestroy
	.type cuTexRefDestroy, @function
cuTexRefDestroy:
	jmp muTexRefDestroy@PLT
	.size cuTexRefDestroy, .-cuTexRefDestroy
	.globl cuTexRefGetAddressMode
	.type cuTexRefGetAddressMode, @function
cuTexRefGetAddressMode:
	jmp muTexRefGetAddressMode@PLT
	.size cuTexRefGetAddressMode, .-cuTexRefGetAddressMode
	.globl cuTexRefGetAddress_v2
	.type cuTexRefGetAddress_v2, @function
cuTexRefGetAddress_v2:
	jmp muTexRefGetAddress_v2@PLT
	.size cuTexRefGetAddress_v2, .-cuTexRefGetAddress_v2
	.globl cuTexRefGetArray
	.type cuTexRefGetArray, @function
cuTexRefGetArray:
	jmp muTexRefGetArray@PLT
	.size cuTexRefGetArray, .-cuTexRefGetArray
	.globl cuTexRefGetBorderColor
	.type cuTexRefGetBorderColor, @function
cuTexRefGetBorderColor:
	jmp muTexRefGetBorderColor@PLT
	.size cuTexRefGetBorderColor, .-cuTexRefGetBorderColor
	.globl cuTexRefGetFilterMode
	.type cuTexRefGetFilterMode, @function
cuTexRefGetFilterMode:
	jmp muTexRefGetFilterMode@PLT
	.size cuTexRefGetFilterMode, .-cuTexRefGetFilterMode
	.globl cuTexRefGetFlags
	.type cuTexRefGetFlags, @function
cuTexRefGetFlags:
	jmp muTexRefGetFlags@PLT
	.size cuTexRefGetFlags, .-cuTexRefGetFlags
	.globl cuTexRefGetFormat
	.type cuTexRefGetFormat, @function
cuTexRefGetFormat:
	jmp muTexRefGetFormat@PLT
	.size cuTexRefGetFormat, .-cuTexRefGetFormat
	.globl cuTexRefGetMaxAnisotropy
	.type cuTexRefGetMaxAnisotropy, @function
cuTexRefGetMaxAnisotropy:
	jmp muTexRefGetMaxAnisotropy@PLT
	.size cuTexRefGetMaxAnisotropy, .-cuTexRefGetMaxAnisotropy
	.globl cuTexRefGetMipmapFilterMode
	.type cuTexRefGetMipmapFilterMode, @function
cuTexRefGetMipmapFilterMode:
	jmp muTexRefGetMipmapFilterMode@PLT
	.size cuTexRefGetMipmapFilterMode, .-cuTexRefGetMipmapFilterMode
	.globl cuTexRefGetMipmapLevelBias
	.type cuTexRefGetMipmapLevelBias, @function
cuTexRefGetMipmapLevelBias:
	jmp muTexRefGetMipmapLevelBias@PLT
	.size cuTexRefGetMipmapLevelBias, .-cuTexRefGetMipmapLevelBias
	.globl cuTexRefGetMipmapLevelClamp
	.type cuTexRefGetMipmapLevelClamp, @function
cuTexRefGetMipmapLevelClamp:
	jmp muTexRefGetMipmapLevelClamp@PLT
	.size cuTexRefGetMipmapLevelClamp, .-cuTexRefGetMipmapLevelClamp
	.globl cuTexRefGetMipmappedArray
	.type cuTexRefGetMipmappedArray, @function
cuTexRefGetMipmappedArray:
	jmp muTexRefGetMipmappedArray@PLT
	.size cuTexRefGetMipmappedArray, .-cuTexRefGetMipmappedArray
	.globl cuTexRefSetAddress2D_v3
	.type cuTexRefSetAddress2D_v3, @function
cuTexRefSetAddress2D_v3:
	jmp muTexRefSetAddress2D_v3@PLT
	.size cuTexRefSetAddress2D_v3, .-cuTexRefSetAddress2D_v3
	.globl cuTexRefSetAddressMode
	.type cuTexRefSetAddressMode, @function
cuTexRefSetAddressMode:
	jmp muTexRefSetAddressMode@PLT
	.size cuTexRefSetAddressMode, .-cuTexRefSetAddressMode
	.globl cuTexRefSetAddress_v2
	.type cuTexRefSetAddress_v2, @function
cuTexRefSetAddress_v2:
	jmp muTexRefSetAddress_v2@PLT
	.size cuTexRefSetAddress_v2, .-cuTexRefSetAddress_v2
	.globl cuTexRefSetArray
	.type cuTexRefSetArray, @function
cuTexRefSetArray:
	jmp muTexRefSetArray@PLT
	.size cuTexRefSetArray, .-cuTexRefSetArray
	.globl cuTexRefSetBorderColor
	.type cuTexRefSetBorderColor, @function
cuTexRefSetBorderColor:
	jmp muTexRefSetBorderColor@PLT
	.size cuTexRefSetBorderColor, .-cuTexRefSetBorderColor
	.globl cuTexRefSetFilterMode
	.type cuTexRefSetFilterMode, @function
cuTexRefSetFilterMode:
	jmp muTexRefSetFilterMode@PLT
	.size cuTexRefSetFilterMode, .-cuTexRefSetFilterMode
	.globl cuTexRefSetFlags
	.type cuTexRefSetFlags, @function
cuTexRefSetFlags:
	jmp muTexRefSetFlags@PLT
	.size cuTexRefSetFlags, .-cuTexRefSetFlags
	.globl cuTexRefSetFormat
	.type cuTexRefSetFormat, @function
cuTexRefSetFormat:
	jmp muTexRefSetFormat@PLT
	.size cuTexRefSetFormat, .-cuTexRefSetFormat
	.globl cuTexRefSetMaxAnisotropy
	.type cuTexRefSetMaxAnisotropy, @function
cuTexRefSetMaxAnisotropy:
	jmp muTexRefSetMaxAnisotropy@PLT
	.size cuTexRefSetMaxAnisotropy, .-cuTexRefSetMaxAnisotropy
	.globl cuTexRefSetMipmapFilterMode
	.type cuTexRefSetMipmapFilterMode, @function
cuTexRefSetMipmapFilterMode:
	jmp muTexRefSetMipmapFilterMode@PLT
	.size cuTexRefSetMipmapFilterMode, .-cuTexRefSetMipmapFilterMode
	.globl cuTexRefSetMipmapLevelBias
	.type cuTexRefSetMipmapLevelBias, @function
cuTexRefSetMipmapLevelBias:
	jmp muTexRefSetMipmapLevelBias@PLT
	.size cuTexRefSetMipmapLevelBias, .-cuTexRefSetMipmapLevelBias
	.globl cuTexRefSetMipmapLevelClamp
	.type cuTexRefSetMipmapLevelClamp, @function
cuTexRefSetMipmapLevelClamp:
	jmp muTexRefSetMipmapLevelClamp@PLT
	.size cuTexRefSetMipmapLevelClamp, .-cuTexRefSetMipmapLevelClamp
	.globl cuTexRefSetMipmappedArray
	.type cuTexRefSetMipmappedArray, @function
cuTexRefSetMipmappedArray:
	jmp muTexRefSetMipmappedArray@PLT
	.size cuTexRefSetMipmappedArray, .-cuTexRefSetMipmappedArray
	.section .note.GNU-stack,"",@progbits
