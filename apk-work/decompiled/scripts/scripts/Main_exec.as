package
{
   import engine.MEngine;
   import engine.MStage;
   import engine.ads.GoogleAnality;
   import engine.ads.HiscoreManager;
   import engine.system.Settings;
   
   [SWF(width="820",height="480",backgroundColor="#000000",frameRate="60")]
   public class Main_exec extends MEngine
   {
      
      private static var refToClasses:GameObjectsSWC;
      
      public static const text:Class = text_txt$871d3ce712c07a9ee787650276490bf72107348574;
      
      public static const sceneslib:Class = scenes_xml$f6e4eeb8d3542f419db7ddb86f0dfa1a1515526845;
      
      public static const objectslib:Class = objects_xml;
      
      public static const reflections:Class = reflections_xml$0599d97da7954da1002fa9b7b3c5687c159118304;
      
      public static const greest:Class = greest_xml;
      
      public static const classes:Class = classes_xml;
      
      public static const sounds:Class = sounds_xml;
      
      public static const fonts:Class = fonts_xml;
      
      public function Main_exec()
      {
         super();
         stop();
         MEngine.c_text = text;
         MEngine.c_sceneslib = sceneslib;
         MEngine.c_objectslib = objectslib;
         MEngine.c_reflections = reflections;
         MEngine.c_greest = greest;
         MEngine.c_classes = classes;
         MEngine.c_sounds = sounds;
         MEngine.c_fonts = fonts;
         Settings.init("insert_your_app_id_here");
         HiscoreManager.init();
         GoogleAnality.init(this,"UA-53660373-4");
      }
      
      override public function init() : void
      {
         MStage.showItSceneNow("mainMenu");
      }
   }
}

