import 'package:chattyapp/core/database/local_database_service.dart';
import 'package:chattyapp/core/services/media_cleanup_service.dart';
import 'package:chattyapp/core/services/offline_queue_manager.dart';
import 'package:chattyapp/core/services/reaction_cache_service.dart';
import 'package:chattyapp/core/services/voice_recording_manager.dart';
import 'package:chattyapp/core/services/app_lifecycle_manager.dart';
import 'package:chattyapp/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:chattyapp/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:chattyapp/features/auth/domain/repositories/auth_repository.dart';
import 'package:chattyapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:chattyapp/features/contacts/data/datasources/contacts_local_data_source.dart';
import 'package:chattyapp/features/contacts/data/datasources/contacts_remote_data_source.dart';
import 'package:chattyapp/features/contacts/data/repositories/contacts_repository_impl.dart';
import 'package:chattyapp/features/contacts/domain/repositories/contacts_repository.dart';
import 'package:chattyapp/features/contacts/presentation/bloc/contacts_bloc.dart';
import 'package:chattyapp/features/chat/data/datasources/chat_local_data_source.dart';
import 'package:chattyapp/features/chat/data/datasources/chat_remote_data_source.dart';
import 'package:chattyapp/features/chat/data/datasources/conversation_local_data_source.dart';
import 'package:chattyapp/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:chattyapp/features/chat/domain/repositories/chat_repository.dart';
import 'package:chattyapp/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_bloc.dart';
import 'package:chattyapp/features/status/domain/repositories/status_repository.dart';
import 'package:chattyapp/features/status/data/repositories/status_repository_impl.dart';
import 'package:chattyapp/features/status/data/datasources/status_remote_data_source.dart';
import 'package:chattyapp/features/status/data/datasources/status_local_data_source.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:uuid/uuid.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // Features - Auth
  // Bloc
  sl.registerFactory(() => AuthBloc(authRepository: sl()));

  // Repository
  sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(remoteDataSource: sl()));

  // Data sources
  sl.registerLazySingleton<AuthRemoteDataSource>(() => AuthRemoteDataSourceImpl(sl(), sl(), sl()));

  // Features - Contacts
  // Bloc
  sl.registerFactory(() => ContactsBloc(contactsRepository: sl()));

  // Repository
  sl.registerLazySingleton<ContactsRepository>(() => ContactsRepositoryImpl(localDataSource: sl(), remoteDataSource: sl()));

  // Data sources
  sl.registerLazySingleton<ContactsLocalDataSource>(() => ContactsLocalDataSourceImpl());
  sl.registerLazySingleton<ContactsRemoteDataSource>(() => ContactsRemoteDataSourceImpl(sl()));

  // Features - Chat
  // Bloc
  sl.registerFactory(() => ChatBloc(chatRepository: sl()));

  // Features - Status
  // Bloc
  sl.registerFactory(() => StatusBloc(statusRepository: sl()));

  // Repository
  sl.registerLazySingleton<StatusRepository>(() => StatusRepositoryImpl(
        remoteDataSource: sl(),
        localDataSource: sl(),
        offlineQueue: sl(),
        connectivity: sl(),
        auth: sl(),
      ));

  // Data sources
  sl.registerLazySingleton<StatusRemoteDataSource>(() => StatusRemoteDataSourceImpl(sl(), sl(), sl()));
  sl.registerLazySingleton<StatusLocalDataSource>(() => StatusLocalDataSourceImpl(sl()));

  // Repository
  sl.registerLazySingleton<ChatRepository>(() => ChatRepositoryImpl(
        remoteDataSource: sl(),
        localDataSource: sl(),
        conversationLocalDataSource: sl(),
        connectivity: sl(),
        uuid: sl(),
        dio: sl(),
        authRepository: sl(),
      ));

  // Data sources
  sl.registerLazySingleton<ChatRemoteDataSource>(() => ChatRemoteDataSourceImpl(sl(), sl()));
  sl.registerLazySingleton<ChatLocalDataSource>(() => ChatLocalDataSourceImpl(sl()));
  sl.registerLazySingleton<ConversationLocalDataSource>(() => ConversationLocalDataSourceImpl(sl()));

  // Core
  sl.registerLazySingleton(() => LocalDatabaseService.instance);

  // Services
  sl.registerLazySingleton<OfflineQueueManager>(() => OfflineQueueManager(
        databaseService: sl(),
        connectivity: sl(),
      ));

  sl.registerLazySingleton<MediaCleanupService>(() => MediaCleanupService(
        databaseService: sl(),
      ));

  sl.registerLazySingleton<ReactionCacheService>(() => ReactionCacheService(
        firestore: sl(),
      ));

  sl.registerFactory<VoiceRecordingManager>(() => VoiceRecordingManager());

  sl.registerLazySingleton<AppLifecycleManager>(() => AppLifecycleManager(
        mediaCleanupService: sl(),
        offlineQueueManager: sl(),
        reactionCacheService: sl(),
        databaseService: sl(),
      ));

  // External
  sl.registerLazySingleton(() => FirebaseAuth.instance);
  sl.registerLazySingleton(() => FirebaseFirestore.instance);
  sl.registerLazySingleton(() => FirebaseStorage.instance);
  sl.registerLazySingleton(() => Connectivity());
  sl.registerLazySingleton(() => Uuid());
  sl.registerLazySingleton(() => Dio());
}
