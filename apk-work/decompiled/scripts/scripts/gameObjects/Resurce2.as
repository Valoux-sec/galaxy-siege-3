package gameObjects
{
   import engine.system.call;
   
   public class Resurce2 extends Resource
   {
      
      public var onTakeCall:String;
      
      public function Resurce2()
      {
         super();
      }
      
      override public function onTake() : Boolean
      {
         if(onTakeCall)
         {
            return call(onTakeCall,this);
         }
         return true;
      }
   }
}

